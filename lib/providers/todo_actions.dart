import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/recurrence.dart';
import '../domain/todo.dart';
import '../services/analytics_service.dart';
import '../services/calendar_sync_service.dart';
import 'achievements_provider.dart';
import 'app_settings_provider.dart';
import 'todos_provider.dart';

/// 되돌리기. 바뀌기 전 상태로 돌려놓는다.
typedef Undo = void Function();

/// 할 일을 바꾸는 모든 길. 화면은 저장소를 직접 만지지 않는다.
///
/// 알림과 홈 위젯은 목록의 변화를 보고 따로 맞춰지므로(`shell/device_sync.dart`) 여기서 다루지 않는다.
class TodoActions {
  TodoActions(this._ref);
  final Ref _ref;

  AppSettings get _settings => _ref.read(appSettingsProvider);

  /// [before] → [after] 를 적용하고 그 반대를 돌려준다. null은 "없음"이다.
  Undo _apply(List<(Todo? before, Todo? after)> changes) {
    final repo = _ref.read(todosRepositoryProvider);
    void run(Iterable<(Todo?, Todo?)> list) {
      for (final (from, to) in list) {
        if (to != null) {
          repo.put(to);
          _pushCalendar(to);
        } else if (from != null) {
          repo.delete(from.id);
          _removeCalendar(from.id);
        }
      }
    }

    run(changes);
    return () {
      // 그사이 계정이 바뀌었으면 되돌릴 곳이 없다. 다른 계정이나 기기에 써 넣지 않는다.
      if (!identical(repo, _ref.read(todosRepositoryProvider))) return;
      run([for (final (b, a) in changes.reversed) (a, b)]);
    };
  }

  void _pushCalendar(Todo t) {
    if (!_settings.calendarSyncEnabled) return;
    CalendarSyncService.instance.push(t, noTime: _settings.calendarSyncNoTime);
    unawaited(_ref.read(achievementsProvider.notifier).setFlag('calendarUsed'));
  }

  void _removeCalendar(String id) {
    if (_settings.calendarSyncEnabled) CalendarSyncService.instance.remove(id);
  }

  String newId() => _ref.read(todosRepositoryProvider).newId();

  Undo add(Todo todo) {
    unawaited(AnalyticsService.instance
        .logTodoCreate(priority: todo.priority, tagCount: todo.tags.length));
    return _apply([(null, todo)]);
  }

  Undo save(Todo before, Todo after) => _apply([(before, after)]);

  Undo delete(Todo todo) {
    unawaited(AnalyticsService.instance.logTodoDelete());
    return _apply([(todo, null)]);
  }

  /// 완료 ↔ 미완료. 반복 항목이면 다음 날짜를 만들고, 완료를 풀면 손대지 않은 다음 항목을 거둔다.
  Undo toggle(Todo todo) {
    final now = _ref.read(nowProvider);
    final next = nextOccurrence(todo, _ref.read(todayProvider));
    final all = {for (final t in _ref.read(todosListProvider)) t.id: t};

    if (todo.completed) {
      final spawned = next == null ? null : all[next.id];
      // 메모나 시각이라도 고쳤으면 사용자의 것이다. 만들어진 그대로일 때만 거둔다.
      final untouched = spawned != null &&
          jsonEncode(spawned.toFields()) == jsonEncode(next!.toFields());
      return _apply([
        (todo, todo.withCompletion(null)),
        if (untouched) (spawned, null),
      ]);
    }

    unawaited(AnalyticsService.instance.logTodoComplete(priority: todo.priority));
    final done = todo.withCompletion(
      // 화면의 시계는 분 단위라 순서가 뭉개진다. 기록에는 실제 시각을 남긴다.
      now.difference(DateTime.now()).abs() < const Duration(minutes: 2)
          ? DateTime.now()
          : now,
    );
    return _apply([
      (todo, _settings.completeMode == 'delete' ? null : done),
      if (next != null && !all.containsKey(next.id)) (null, next),
    ]);
  }

  Undo moveTo(List<Todo> todos, String day) => _apply([
        for (final t in todos)
          if (t.date != day) (t, t.copyWith(date: day)),
      ]);

  Undo toggleSubtask(Todo todo, int index) => _apply([
        (
          todo,
          todo.copyWith(subtasks: [
            for (final (i, s) in todo.subtasks.indexed)
              i == index ? s.copyWith(completed: !s.completed) : s,
          ]),
        ),
      ]);
}

final todoActionsProvider = Provider<TodoActions>(TodoActions.new);
