import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/todo.dart';
import '../providers/achievements_provider.dart';
import '../providers/app_settings_provider.dart';
import '../providers/todos_provider.dart';
import '../widgets/todo_editor_sheet.dart';
import 'analytics_service.dart';
import 'calendar_sync_service.dart';
import 'notifications_service.dart';

/// Todo의 토글/삭제/복구/일정변경 등 변경에 따라붙는 부가 효과
/// (알림 취소/재예약, 반복 occurrence 생성, analytics, 캘린더 동기화, 업적 체크)를 한 곳에서 관리한다.
class TodoActions {
  TodoActions(this.ref);
  final WidgetRef ref;

  /// 체크박스 토글. completeMode 가 'delete' 면 완료 시 즉시 삭제 처리.
  Future<void> toggle(Todo t) async {
    final repo = ref.read(todosRepositoryProvider);
    final completeMode = ref.read(appSettingsProvider).completeMode;

    if (completeMode == 'delete' && !t.completed) {
      await repo.delete(t.id);
      unawaited(NotificationsService.instance.cancel(t.id));
      unawaited(
          AnalyticsService.instance.logTodoComplete(priority: t.priority));
      unawaited(_spawnNextOccurrence(t));
      _syncDelete(t.id);
      return;
    }

    await repo.toggleComplete(t);
    if (!t.completed) {
      unawaited(NotificationsService.instance.cancel(t.id));
      unawaited(
          AnalyticsService.instance.logTodoComplete(priority: t.priority));
      unawaited(_spawnNextOccurrence(t));
    }
  }

  /// 한 줄 삭제. 알림/캘린더/analytics 전부 정리.
  Future<void> delete(Todo t) async {
    await ref.read(todosRepositoryProvider).delete(t.id);
    unawaited(NotificationsService.instance.cancel(t.id));
    unawaited(AnalyticsService.instance.logTodoDelete());
    _syncDelete(t.id);
  }

  /// 스와이프 삭제 후 실행 취소(Undo) 복구.
  Future<String> restore(Todo t) async {
    final repo = ref.read(todosRepositoryProvider);
    final newId = await repo.add(
      text: t.text,
      description: t.description,
      date: t.date,
      time: t.time,
      tags: t.tags,
      priority: t.priority,
      reminderOffset: t.reminderOffset,
      subtasks: t.subtasks,
      recurrence: t.recurrence,
      recurrenceEnd: t.recurrenceEnd,
      completed: t.completed,
    );
    final restored = Todo(
      id: newId,
      uid: t.uid,
      text: t.text,
      description: t.description,
      date: t.date,
      time: t.time,
      tags: t.tags,
      priority: t.priority,
      completed: t.completed,
      reminderOffset: t.reminderOffset,
      subtasks: t.subtasks,
      recurrence: t.recurrence,
      recurrenceEnd: t.recurrenceEnd,
    );
    if (!restored.completed) {
      unawaited(_rescheduleIfNeeded(restored));
    }
    _syncPush(restored);
    return newId;
  }

  /// 특정 날짜로 일정 이동 (예: 내일로 미루기 / 오늘로 당기기).
  Future<void> rescheduleTo(Todo t, String newDate) async {
    if (t.date == newDate) return;
    final updated = t.copyWith(date: newDate);
    await ref.read(todosRepositoryProvider).update(updated);
    unawaited(_rescheduleIfNeeded(updated));
    _syncPush(updated);
  }

  /// 밀린 할 일을 오늘 날짜로 한 번에 이동.
  Future<void> moveOverdueToToday(List<Todo> overdue) async {
    if (overdue.isEmpty) return;
    final today = dateKey(DateTime.now());
    final ids = overdue.map((t) => t.id).toList();
    await ref.read(todosRepositoryProvider).bulkUpdateDate(ids, today);
    for (final t in overdue) {
      final updated = t.copyWith(date: today);
      unawaited(_rescheduleIfNeeded(updated));
      _syncPush(updated);
    }
  }

  /// 같은 날짜에 할 일 복제.
  Future<void> duplicate(Todo t) async {
    await ref.read(todosRepositoryProvider).add(
          text: t.text,
          description: t.description,
          date: t.date,
          time: t.time,
          tags: t.tags,
          priority: t.priority,
          reminderOffset: t.reminderOffset,
          subtasks: t.subtasks.map((s) => s.copyWith(completed: false)).toList(),
          recurrence: t.recurrence,
          recurrenceEnd: t.recurrenceEnd,
        );
  }

  /// 우선순위 빠른 변경.
  Future<void> setPriority(Todo t, String priority) async {
    if (t.priority == priority) return;
    final updated = t.copyWith(priority: priority);
    await ref.read(todosRepositoryProvider).update(updated);
    unawaited(_rescheduleIfNeeded(updated));
  }

  /// 서브태스크 한 개 토글 후 todo 업데이트.
  Future<void> toggleSubtask(Todo t, int idx) async {
    final repo = ref.read(todosRepositoryProvider);
    final updated = [
      for (var i = 0; i < t.subtasks.length; i++)
        if (i == idx)
          t.subtasks[i].copyWith(completed: !t.subtasks[i].completed)
        else
          t.subtasks[i],
    ];
    await repo.update(t.copyWith(subtasks: updated));
    unawaited(ref
        .read(achievementsProvider.notifier)
        .checkAgainst(ref.read(todosListProvider)));
  }

  Future<void> _rescheduleIfNeeded(Todo todo) async {
    if (todo.completed || todo.reminderOffset < 0) {
      await NotificationsService.instance.cancel(todo.id);
      return;
    }
    final s = ref.read(appSettingsProvider);
    final when = scheduleAtFor(todo, s);
    if (when == null || when.isBefore(DateTime.now())) {
      await NotificationsService.instance.cancel(todo.id);
      return;
    }
    final granted = await NotificationsService.instance.isPermissionGranted();
    if (!granted) return;
    await NotificationsService.instance.scheduleTodo(
      todoId: todo.id,
      title: todo.text,
      body: todo.description.isEmpty ? todo.time : todo.description,
      when: when,
      priority: todo.priority,
    );
  }

  void _syncPush(Todo todo) {
    final s = ref.read(appSettingsProvider);
    if (!s.calendarSyncEnabled) return;
    unawaited(CalendarSyncService.instance
        .pushTodo(todo, syncNoTimePolicy: s.calendarSyncNoTime));
  }

  void _syncDelete(String id) {
    if (ref.read(appSettingsProvider).calendarSyncEnabled) {
      unawaited(CalendarSyncService.instance.deleteTodo(id));
    }
  }

  /// 반복 일정 완료 시 다음 occurrence 자동 생성.
  Future<void> _spawnNextOccurrence(Todo t) async {
    if (t.recurrence == 'none') return;
    final repo = ref.read(todosRepositoryProvider);
    final next = _nextOccurrenceDate(t.date, t.recurrence);
    if (next == null) return;
    if (t.recurrenceEnd.isNotEmpty &&
        next.compareTo(t.recurrenceEnd) > 0) {
      return;
    }
    await repo.add(
      text: t.text,
      description: t.description,
      date: next,
      time: t.time,
      tags: t.tags,
      priority: t.priority,
      reminderOffset: t.reminderOffset,
      subtasks:
          t.subtasks.map((s) => s.copyWith(completed: false)).toList(),
      recurrence: t.recurrence,
      recurrenceEnd: t.recurrenceEnd,
    );
  }

  String? _nextOccurrenceDate(String date, String recurrence) {
    final base = parseDateKey(date);
    switch (recurrence) {
      case 'daily':
        return dateKey(base.add(const Duration(days: 1)));
      case 'weekly':
        return dateKey(base.add(const Duration(days: 7)));
      case 'monthly':
        return dateKey(DateTime(base.year, base.month + 1, base.day));
      default:
        return null;
    }
  }
}
