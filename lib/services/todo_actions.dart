import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show visibleForTesting;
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

  /// 위젯 ref가 언마운트된 뒤에도(예: 스와이프 삭제 후 스낵바 실행 취소) 안전하게 복구할 수 있는 정적 헬퍼.
  static Future<String> restoreTodo({
    required TodosRepository repo,
    required AppSettings settings,
    required Todo todo,
  }) async {
    final newId = await repo.add(
      text: todo.text,
      description: todo.description,
      date: todo.date,
      time: todo.time,
      tags: todo.tags,
      priority: todo.priority,
      reminderOffset: todo.reminderOffset,
      subtasks: todo.subtasks,
      recurrence: todo.recurrence,
      recurrenceEnd: todo.recurrenceEnd,
      completed: todo.completed,
    );
    final restored = Todo(
      id: newId,
      uid: todo.uid,
      text: todo.text,
      description: todo.description,
      date: todo.date,
      time: todo.time,
      tags: todo.tags,
      priority: todo.priority,
      completed: todo.completed,
      reminderOffset: todo.reminderOffset,
      subtasks: todo.subtasks,
      recurrence: todo.recurrence,
      recurrenceEnd: todo.recurrenceEnd,
    );
    if (!restored.completed) {
      unawaited(_rescheduleFor(restored, settings));
    }
    _syncPushFor(restored, settings);
    return newId;
  }

  static Future<void> _rescheduleFor(Todo todo, AppSettings settings) async {
    if (todo.completed || todo.reminderOffset < 0) {
      await NotificationsService.instance.cancel(todo.id);
      return;
    }
    final when = scheduleAtFor(todo, settings);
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

  static void _syncPushFor(Todo todo, AppSettings settings) {
    if (!settings.calendarSyncEnabled) return;
    unawaited(CalendarSyncService.instance
        .pushTodo(todo, syncNoTimePolicy: settings.calendarSyncNoTime));
  }

  static void _syncDeleteFor(String id, AppSettings settings) {
    if (!settings.calendarSyncEnabled) return;
    unawaited(CalendarSyncService.instance.deleteTodo(id));
  }

  /// 위젯 ref가 언마운트된 뒤에도(예: 스와이프 삭제 직후) 안전하게 삭제 부가 효과를 처리하는 정적 헬퍼.
  static Future<void> deleteTodo({
    required TodosRepository repo,
    required AppSettings settings,
    required Todo todo,
  }) async {
    await repo.delete(todo.id);
    unawaited(NotificationsService.instance.cancel(todo.id));
    unawaited(AnalyticsService.instance.logTodoDelete());
    _syncDeleteFor(todo.id, settings);
  }

  /// 체크박스 토글. completeMode 가 'delete' 면 완료 시 즉시 삭제 처리.
  Future<void> toggle(Todo t) async {
    final repo = ref.read(todosRepositoryProvider);
    final settings = ref.read(appSettingsProvider);
    final completeMode = settings.completeMode;

    if (completeMode == 'delete' && !t.completed) {
      await repo.delete(t.id);
      unawaited(NotificationsService.instance.cancel(t.id));
      unawaited(
          AnalyticsService.instance.logTodoComplete(priority: t.priority));
      unawaited(_spawnNextOccurrence(repo: repo, settings: settings, todo: t));
      _syncDeleteFor(t.id, settings);
      return;
    }

    await repo.toggleComplete(t);
    if (!t.completed) {
      unawaited(NotificationsService.instance.cancel(t.id));
      unawaited(
          AnalyticsService.instance.logTodoComplete(priority: t.priority));
      unawaited(_spawnNextOccurrence(repo: repo, settings: settings, todo: t));
    }
  }

  /// 한 줄 삭제. 알림/캘린더/analytics 전부 정리.
  Future<void> delete(Todo t) {
    return deleteTodo(
      repo: ref.read(todosRepositoryProvider),
      settings: ref.read(appSettingsProvider),
      todo: t,
    );
  }

  /// 스와이프 삭제 후 실행 취소(Undo) 복구.
  Future<String> restore(Todo t) {
    return restoreTodo(
      repo: ref.read(todosRepositoryProvider),
      settings: ref.read(appSettingsProvider),
      todo: t,
    );
  }

  /// 특정 날짜로 일정 이동 (예: 내일로 미루기 / 오늘로 당기기).
  Future<void> rescheduleTo(Todo t, String newDate) async {
    if (t.date == newDate) return;
    final repo = ref.read(todosRepositoryProvider);
    final settings = ref.read(appSettingsProvider);
    final updated = t.copyWith(date: newDate);
    await repo.update(updated);
    unawaited(_rescheduleFor(updated, settings));
    _syncPushFor(updated, settings);
  }

  /// 밀린 할 일을 오늘 날짜로 한 번에 이동.
  Future<void> moveOverdueToToday(List<Todo> overdue) async {
    if (overdue.isEmpty) return;
    final repo = ref.read(todosRepositoryProvider);
    final settings = ref.read(appSettingsProvider);
    final today = dateKey(DateTime.now());
    final ids = overdue.map((t) => t.id).toList();
    await repo.bulkUpdateDate(ids, today);
    for (final t in overdue) {
      final updated = t.copyWith(date: today);
      unawaited(_rescheduleFor(updated, settings));
      _syncPushFor(updated, settings);
    }
  }

  /// 같은 날짜에 할 일 복제 (알림/캘린더 동기화 포함).
  Future<String> duplicate(Todo t) async {
    final repo = ref.read(todosRepositoryProvider);
    final settings = ref.read(appSettingsProvider);
    final cleanSubtasks =
        t.subtasks.map((s) => s.copyWith(completed: false)).toList();
    final newId = await repo.add(
      text: t.text,
      description: t.description,
      date: t.date,
      time: t.time,
      tags: t.tags,
      priority: t.priority,
      reminderOffset: t.reminderOffset,
      subtasks: cleanSubtasks,
      recurrence: t.recurrence,
      recurrenceEnd: t.recurrenceEnd,
    );
    final duplicated = Todo(
      id: newId,
      uid: t.uid,
      text: t.text,
      description: t.description,
      date: t.date,
      time: t.time,
      tags: t.tags,
      priority: t.priority,
      reminderOffset: t.reminderOffset,
      subtasks: cleanSubtasks,
      recurrence: t.recurrence,
      recurrenceEnd: t.recurrenceEnd,
    );
    unawaited(_rescheduleFor(duplicated, settings));
    _syncPushFor(duplicated, settings);
    return newId;
  }

  /// 우선순위 빠른 변경.
  Future<void> setPriority(Todo t, String priority) async {
    if (t.priority == priority) return;
    final repo = ref.read(todosRepositoryProvider);
    final settings = ref.read(appSettingsProvider);
    final updated = t.copyWith(priority: priority);
    await repo.update(updated);
    unawaited(_rescheduleFor(updated, settings));
  }

  /// 서브태스크 한 개 토글 후 todo 업데이트.
  Future<void> toggleSubtask(Todo t, int idx) async {
    final repo = ref.read(todosRepositoryProvider);
    final achievements = ref.read(achievementsProvider.notifier);
    final updated = [
      for (var i = 0; i < t.subtasks.length; i++)
        if (i == idx)
          t.subtasks[i].copyWith(completed: !t.subtasks[i].completed)
        else
          t.subtasks[i],
    ];
    await repo.update(t.copyWith(subtasks: updated));
    final allTodos = await repo.snapshot();
    unawaited(achievements.checkAgainst(allTodos));
  }

  /// 반복 일정 완료 시 다음 occurrence 자동 생성.
  static Future<void> _spawnNextOccurrence({
    required TodosRepository repo,
    required AppSettings settings,
    required Todo todo,
  }) async {
    if (todo.recurrence == 'none') return;
    final next = nextOccurrenceDate(todo.date, todo.recurrence);
    if (next == null) return;
    if (todo.recurrenceEnd.isNotEmpty &&
        next.compareTo(todo.recurrenceEnd) > 0) {
      return;
    }
    final cleanSubtasks =
        todo.subtasks.map((s) => s.copyWith(completed: false)).toList();
    final newId = await repo.add(
      text: todo.text,
      description: todo.description,
      date: next,
      time: todo.time,
      tags: todo.tags,
      priority: todo.priority,
      reminderOffset: todo.reminderOffset,
      subtasks: cleanSubtasks,
      recurrence: todo.recurrence,
      recurrenceEnd: todo.recurrenceEnd,
    );
    final nextTodo = Todo(
      id: newId,
      uid: todo.uid,
      text: todo.text,
      description: todo.description,
      date: next,
      time: todo.time,
      tags: todo.tags,
      priority: todo.priority,
      reminderOffset: todo.reminderOffset,
      subtasks: cleanSubtasks,
      recurrence: todo.recurrence,
      recurrenceEnd: todo.recurrenceEnd,
    );
    unawaited(_rescheduleFor(nextTodo, settings));
    _syncPushFor(nextTodo, settings);
  }

  /// 반복 일정의 다음 날짜(yyyy-MM-dd). 반복이 없거나 알 수 없으면 null.
  ///
  /// 일·주 단위는 시간(Duration)이 아니라 달력 날짜로 더한다. 서머타임이 끝나는 날에는 하루가 25시간이라
  /// `Duration(days: 1)`을 더하면 같은 날 23시가 되어 같은 날짜가 다시 생성된다.
  /// 월 단위는 다음 달에 그 날이 없으면(예: 1월 31일 → 2월) 다음 달의 마지막 날로 맞춘다.
  /// 그대로 `DateTime(y, m + 1, 31)`을 쓰면 3월 3일처럼 한 달을 건너뛴다.
  @visibleForTesting
  static String? nextOccurrenceDate(String date, String recurrence) {
    final base = parseDateKey(date);
    switch (recurrence) {
      case 'daily':
        return dateKey(DateTime(base.year, base.month, base.day + 1));
      case 'weekly':
        return dateKey(DateTime(base.year, base.month, base.day + 7));
      case 'monthly':
        final lastDayOfNextMonth = DateTime(base.year, base.month + 2, 0).day;
        final day =
            base.day > lastDayOfNextMonth ? lastDayOfNextMonth : base.day;
        return dateKey(DateTime(base.year, base.month + 1, day));
      default:
        return null;
    }
  }
}
