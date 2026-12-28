import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/day.dart';
import '../data/account.dart';
import '../data/todos_repository.dart';
import '../domain/record.dart';
import '../domain/todo.dart';

/// main()에서 미리 받은 인스턴스를 override로 넣는다.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError('override in main()'),
);

final todosRepositoryProvider = Provider<TodosRepository>((ref) {
  final uid = ref.watch(currentUidProvider);
  final repo = uid == null
      ? LocalTodosRepository(ref.watch(sharedPreferencesProvider))
      : FirestoreTodosRepository(uid);
  ref.onDispose(repo.dispose);
  return repo;
});

final todosStreamProvider = StreamProvider<List<Todo>>(
  (ref) => ref.watch(todosRepositoryProvider).watch(),
);

final todosListProvider = Provider<List<Todo>>(
  (ref) => ref.watch(todosStreamProvider).value ?? const [],
);

// ─────────────────────────── 시계 ───────────────────────────

/// 분마다 바뀌는 현재 시각. '지금' 바늘과 날짜 넘김이 이 값을 본다.
class NowNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    _schedule();
    return DateTime.now();
  }

  void _schedule() {
    _timer?.cancel();
    final now = DateTime.now();
    _timer = Timer(
      Duration(milliseconds: 60000 - (now.second * 1000 + now.millisecond) + 20),
      refresh,
    );
  }

  /// 앱이 뒤에 있는 동안 타이머가 멈출 수 있어, 돌아올 때도 부른다.
  void refresh() {
    state = DateTime.now();
    _schedule();
  }
}

final nowProvider = NotifierProvider<NowNotifier, DateTime>(NowNotifier.new);

final todayProvider = Provider<String>((ref) => dateKey(ref.watch(nowProvider)));

/// 화면이 보고 있는 날. 고르지 않았으면 오늘을 따라간다(자정이 지나면 함께 넘어간다).
class SelectedDayNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String day) =>
      state = day == ref.read(todayProvider) ? null : day;
  void backToToday() => state = null;
}

final _pickedDayProvider =
    NotifierProvider<SelectedDayNotifier, String?>(SelectedDayNotifier.new);

final selectedDayProvider = Provider<String>(
  (ref) => ref.watch(_pickedDayProvider) ?? ref.watch(todayProvider),
);

final dayPickerProvider = _pickedDayProvider.notifier;

// ─────────────────────────── 파생 ───────────────────────────

final todosByDayProvider = Provider<Map<String, List<Todo>>>((ref) {
  final map = <String, List<Todo>>{};
  for (final t in ref.watch(todosListProvider)) {
    (map[t.date] ??= []).add(t);
  }
  for (final list in map.values) {
    list.sort(compareTodos);
  }
  return map;
});

/// 오늘 이전의 끝내지 않은 일. 오래된 것부터.
final overdueProvider = Provider<List<Todo>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(todosListProvider)
      .where((t) =>
          !t.completed && t.date.isNotEmpty && t.date.compareTo(today) < 0)
      .toList()
    ..sort((a, b) {
      final byDay = a.date.compareTo(b.date);
      return byDay != 0 ? byDay : compareTodos(a, b);
    });
});

/// 많이 쓴 순서의 태그와 남은 일 수.
final tagsProvider = Provider<List<({String tag, int open, int total})>>((ref) {
  final open = <String, int>{};
  final total = <String, int>{};
  for (final t in ref.watch(todosListProvider)) {
    for (final tag in t.tags) {
      total[tag] = (total[tag] ?? 0) + 1;
      if (!t.completed) open[tag] = (open[tag] ?? 0) + 1;
    }
  }
  return [
    for (final e in total.entries)
      (tag: e.key, open: open[e.key] ?? 0, total: e.value),
  ]..sort((a, b) {
      final byTotal = b.total.compareTo(a.total);
      return byTotal != 0 ? byTotal : a.tag.compareTo(b.tag);
    });
});

final recordProvider = Provider<Record>(
  (ref) => Record.of(ref.watch(todosListProvider), ref.watch(todayProvider)),
);
