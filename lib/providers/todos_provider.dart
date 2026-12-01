import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/subtask.dart';
import '../models/todo.dart';
import 'auth_provider.dart';

// ─────────────────────────── 날짜 헬퍼 + selectedDate ───────────────────────────

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return DateTime.now();
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return DateTime.now();
  return DateTime(y, m, d);
}

const Map<String, int> _priorityOrder = {
  'urgent': 0,
  'high': 1,
  'medium': 2,
  'low': 3,
};

/// 표준 Todo 정렬: 미완료 우선 → 시간 오름차순 → 우선순위 순.
int compareTodos(Todo a, Todo b) {
  if (a.completed != b.completed) return a.completed ? 1 : -1;
  final at = a.time.isEmpty ? '99:99' : a.time;
  final bt = b.time.isEmpty ? '99:99' : b.time;
  final tc = at.compareTo(bt);
  if (tc != 0) return tc;
  final ap = _priorityOrder[a.priority] ?? 2;
  final bp = _priorityOrder[b.priority] ?? 2;
  return ap.compareTo(bp);
}

class SelectedDateNotifier extends Notifier<String> {
  @override
  String build() => dateKey(DateTime.now());

  void set(String date) => state = date;

  void shiftDays(int days) {
    final cur = parseDateKey(state);
    state = dateKey(cur.add(Duration(days: days)));
  }

  void resetToToday() => state = dateKey(DateTime.now());
}

final selectedDateProvider =
    NotifierProvider<SelectedDateNotifier, String>(SelectedDateNotifier.new);

// ─────────────────────────── SharedPreferences ───────────────────────────

/// main()에서 미리 받은 인스턴스를 override로 넣음.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError('main()에서 override 필요'),
);

// ─────────────────────────── Repository 인터페이스 ───────────────────────────

abstract class TodosRepository {
  Stream<List<Todo>> watch();

  Future<String> add({
    required String text,
    required String date,
    String description = '',
    String time = '',
    List<String> tags = const [],
    String priority = 'medium',
    int reminderOffset = -1,
    List<Subtask> subtasks = const [],
    String recurrence = 'none',
    String recurrenceEnd = '',
    bool completed = false,
  });

  Future<void> update(Todo todo);
  Future<void> toggleComplete(Todo todo);
  Future<void> delete(String id);

  /// 여러 할 일의 날짜를 일괄 변경 (밀린 할 일 오늘로 이동 등).
  Future<void> bulkUpdateDate(List<String> ids, String targetDate);

  /// 마이그레이션용 — 한 번에 여러 건 추가.
  Future<void> bulkAdd(Iterable<Todo> todos);

  /// 마이그레이션용 — 현재 보관 중인 todos 한 번 스냅샷.
  Future<List<Todo>> snapshot();

  /// 마이그레이션 후 로컬을 비울 때 사용.
  Future<void> clearAll();
}

// ─────────────────────────── Firestore 구현 ───────────────────────────

class FirestoreTodosRepository implements TodosRepository {
  FirestoreTodosRepository(this._uid);
  final String _uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('todos');

  Query<Map<String, dynamic>> get _q => _col.where('uid', isEqualTo: _uid);

  @override
  Stream<List<Todo>> watch() => _q
      .snapshots()
      .map((snap) => snap.docs.map(Todo.fromFirestore).toList());

  @override
  Future<String> add({
    required String text,
    required String date,
    String description = '',
    String time = '',
    List<String> tags = const [],
    String priority = 'medium',
    int reminderOffset = -1,
    List<Subtask> subtasks = const [],
    String recurrence = 'none',
    String recurrenceEnd = '',
    bool completed = false,
  }) async {
    final doc = await _col.add({
      'uid': _uid,
      'text': text,
      'description': description,
      'date': date,
      'time': time,
      'tags': tags,
      'priority': priority,
      'completed': completed,
      'createdAt': FieldValue.serverTimestamp(),
      'reminderOffset': reminderOffset,
      'subtasks': subtasks.map((s) => s.toJson()).toList(),
      'recurrence': recurrence,
      'recurrenceEnd': recurrenceEnd,
    });
    return doc.id;
  }

  @override
  Future<void> update(Todo todo) async {
    await _col.doc(todo.id).update({
      'text': todo.text,
      'description': todo.description,
      'date': todo.date,
      'time': todo.time,
      'tags': todo.tags,
      'priority': todo.priority,
      'reminderOffset': todo.reminderOffset,
      'subtasks': todo.subtasks.map((s) => s.toJson()).toList(),
      'recurrence': todo.recurrence,
      'recurrenceEnd': todo.recurrenceEnd,
    });
  }

  @override
  Future<void> toggleComplete(Todo todo) async {
    await _col.doc(todo.id).update({'completed': !todo.completed});
  }

  @override
  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }

  @override
  Future<void> bulkUpdateDate(List<String> ids, String targetDate) async {
    if (ids.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final id in ids) {
      batch.update(_col.doc(id), {'date': targetDate});
    }
    await batch.commit();
  }

  @override
  Future<void> bulkAdd(Iterable<Todo> todos) async {
    final batch = FirebaseFirestore.instance.batch();
    for (final t in todos) {
      batch.set(_col.doc(), {
        'uid': _uid,
        'text': t.text,
        'description': t.description,
        'date': t.date,
        'time': t.time,
        'tags': t.tags,
        'priority': t.priority,
        'completed': t.completed,
        'createdAt': t.createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(t.createdAt!),
      });
    }
    await batch.commit();
  }

  @override
  Future<List<Todo>> snapshot() async {
    final snap = await _q.get();
    return snap.docs.map(Todo.fromFirestore).toList();
  }

  @override
  Future<void> clearAll() async {
    // 클라우드는 의도적으로 비우지 않음 — 마이그레이션 후 로컬만 clearAll 대상.
  }
}

// ─────────────────────────── Local 구현 (Optimistic + Debounced Flush) ───────────────────────────

class LocalTodosRepository implements TodosRepository {
  LocalTodosRepository(this._prefs) {
    _cache = _load();
  }

  static const _storageKey = 'todos.local.v1';
  final SharedPreferences _prefs;
  late List<Todo> _cache;
  final _controller = StreamController<List<Todo>>.broadcast();
  Timer? _persistTimer;
  int _seq = 0;

  List<Todo> _load() {
    final raw = _prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return <Todo>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((j) => Todo.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <Todo>[];
    }
  }

  void _emitAndSchedulePersist() {
    _controller.add(List.unmodifiable(_cache));
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 120), () {
      unawaited(_persistNow());
    });
  }

  Future<void> _persistNow() async {
    _persistTimer?.cancel();
    _persistTimer = null;
    await _prefs.setString(
      _storageKey,
      jsonEncode(_cache.map((t) => t.toJson()).toList()),
    );
  }

  String _newId() {
    _seq += 1;
    return 'local-${DateTime.now().microsecondsSinceEpoch}-$_seq';
  }

  @override
  Stream<List<Todo>> watch() async* {
    yield List.unmodifiable(_cache);
    yield* _controller.stream;
  }

  @override
  Future<String> add({
    required String text,
    required String date,
    String description = '',
    String time = '',
    List<String> tags = const [],
    String priority = 'medium',
    int reminderOffset = -1,
    List<Subtask> subtasks = const [],
    String recurrence = 'none',
    String recurrenceEnd = '',
    bool completed = false,
  }) async {
    final id = _newId();
    _cache = [
      ..._cache,
      Todo(
        id: id,
        uid: 'local',
        text: text,
        description: description,
        date: date,
        time: time,
        tags: tags,
        priority: priority,
        completed: completed,
        createdAt: DateTime.now(),
        reminderOffset: reminderOffset,
        subtasks: subtasks,
        recurrence: recurrence,
        recurrenceEnd: recurrenceEnd,
      ),
    ];
    _emitAndSchedulePersist();
    return id;
  }

  @override
  Future<void> update(Todo todo) async {
    _cache = _cache.map((t) => t.id == todo.id ? todo : t).toList();
    _emitAndSchedulePersist();
  }

  @override
  Future<void> toggleComplete(Todo todo) async {
    _cache = _cache
        .map((t) => t.id == todo.id ? t.copyWith(completed: !t.completed) : t)
        .toList();
    _emitAndSchedulePersist();
  }

  @override
  Future<void> delete(String id) async {
    _cache = _cache.where((t) => t.id != id).toList();
    _emitAndSchedulePersist();
  }

  @override
  Future<void> bulkUpdateDate(List<String> ids, String targetDate) async {
    if (ids.isEmpty) return;
    final idSet = ids.toSet();
    _cache = _cache
        .map((t) => idSet.contains(t.id) ? t.copyWith(date: targetDate) : t)
        .toList();
    _emitAndSchedulePersist();
  }

  @override
  Future<void> bulkAdd(Iterable<Todo> todos) async {
    _cache = [..._cache, ...todos];
    _controller.add(List.unmodifiable(_cache));
    await _persistNow();
  }

  @override
  Future<List<Todo>> snapshot() async => List.unmodifiable(_cache);

  @override
  Future<void> clearAll() async {
    _cache = <Todo>[];
    _controller.add(const <Todo>[]);
    await _persistNow();
  }
}

// ─────────────────────────── 분기 프로바이더 ───────────────────────────

/// 로그인 안 됨 → LocalTodosRepository
/// 로그인 됨(익명 포함) → FirestoreTodosRepository(uid)
final todosRepositoryProvider = Provider<TodosRepository>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return LocalTodosRepository(ref.watch(sharedPreferencesProvider));
  }
  return FirestoreTodosRepository(uid);
});

final todosStreamProvider = StreamProvider<List<Todo>>((ref) {
  return ref.watch(todosRepositoryProvider).watch();
});

// ─────────────────────────── 메모이즈 파생 프로바이더 ───────────────────────────

/// 현재 로딩된 전체 Todo 리스트 (항상 즉시 접근 가능).
final todosListProvider = Provider<List<Todo>>((ref) {
  return ref.watch(todosStreamProvider).asData?.value ?? const <Todo>[];
});

/// 날짜(YYYY-MM-DD)별로 그룹핑 및 정렬된 맵. 리스트가 바뀔 때 단 한 번 계산.
final todosByDateMapProvider = Provider<Map<String, List<Todo>>>((ref) {
  final todos = ref.watch(todosListProvider);
  final map = <String, List<Todo>>{};
  for (final t in todos) {
    map.putIfAbsent(t.date, () => <Todo>[]).add(t);
  }
  for (final list in map.values) {
    list.sort(compareTodos);
  }
  return map;
});

/// 캘린더 리본/월간뷰 O(1) 조회용 날짜별 요약 정보.
final dateStatsMapProvider =
    Provider<Map<String, ({int total, int done, bool hasUrgent})>>((ref) {
  final byDate = ref.watch(todosByDateMapProvider);
  return {
    for (final entry in byDate.entries)
      entry.key: (
        total: entry.value.length,
        done: entry.value.where((t) => t.completed).length,
        hasUrgent: entry.value.any((t) => !t.completed && t.priority == 'urgent'),
      ),
  };
});

/// 현재 선택된 날짜의 정렬된 할 일 목록.
final selectedDateTodosProvider = Provider<List<Todo>>((ref) {
  final selected = ref.watch(selectedDateProvider);
  final byDate = ref.watch(todosByDateMapProvider);
  return byDate[selected] ?? const <Todo>[];
});

/// 자정 경과 및 앱 복귀 시 자동 갱신되는 오늘 날짜 키(YYYY-MM-DD).
class CurrentDayNotifier extends Notifier<String> {
  Timer? _midnightTimer;

  @override
  String build() {
    ref.onDispose(() => _midnightTimer?.cancel());
    _scheduleNextMidnight();
    return dateKey(DateTime.now());
  }

  void _scheduleNextMidnight() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay =
        nextMidnight.difference(now) + const Duration(milliseconds: 50);
    _midnightTimer = Timer(delay, () {
      refresh();
      _scheduleNextMidnight();
    });
  }

  void refresh() {
    final current = dateKey(DateTime.now());
    if (state != current) {
      state = current;
    }
  }
}

final currentDayProvider =
    NotifierProvider<CurrentDayNotifier, String>(CurrentDayNotifier.new);

/// 오늘 이전 날짜의 미완료(밀린) 할 일 목록.
final overdueTodosProvider = Provider<List<Todo>>((ref) {
  final todos = ref.watch(todosListProvider);
  final today = ref.watch(currentDayProvider);
  final overdue = todos
      .where((t) => !t.completed && t.date.compareTo(today) < 0)
      .toList()
    ..sort((a, b) {
      final dc = a.date.compareTo(b.date);
      return dc != 0 ? dc : compareTodos(a, b);
    });
  return overdue;
});

class TagStat {
  const TagStat({
    required this.tag,
    required this.total,
    required this.done,
    required this.todos,
  });

  final String tag;
  final int total;
  final int done;
  final List<Todo> todos;

  double get progress => total == 0 ? 0.0 : done / total;
}

class TodoStatsSummary {
  const TodoStatsSummary({
    required this.streak,
    required this.bestStreak,
    required this.weekDone,
    required this.monthDone,
    required this.totalDone,
    required this.totalCount,
    required this.completionRate,
    required this.dailyDoneCounts,
    required this.weeklyDone,
    required this.weeklyTotal,
    required this.tagStats,
    required this.allTags,
    required this.urgentIncompleteCount,
    required this.recurringActiveCount,
    required this.upcomingIncompleteCount,
  });

  final int streak;
  final int bestStreak;
  final int weekDone;
  final int monthDone;
  final int totalDone;
  final int totalCount;
  final double completionRate;
  final Map<String, int> dailyDoneCounts;
  final List<int> weeklyDone;
  final List<int> weeklyTotal;
  final List<TagStat> tagStats;
  final List<String> allTags;
  final int urgentIncompleteCount;
  final int recurringActiveCount;
  final int upcomingIncompleteCount;
}

/// 통계/컬렉션/태그 자동완성/홈 스트릭을 한 번에 메모이즈 계산.
final todoStatsSummaryProvider = Provider<TodoStatsSummary>((ref) {
  final todos = ref.watch(todosListProvider);
  final todayKey = ref.watch(currentDayProvider);
  final today = parseDateKey(todayKey);
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  final weekEnd = weekStart.add(const Duration(days: 7));

  int weekDone = 0;
  int monthDone = 0;
  int totalDone = 0;
  int urgentIncompleteCount = 0;
  int recurringActiveCount = 0;
  int upcomingIncompleteCount = 0;

  final dailyDoneCounts = <String, int>{};
  final weeklyDone = List<int>.filled(7, 0);
  final weeklyTotal = List<int>.filled(7, 0);
  final tagBuckets = <String, List<Todo>>{};

  for (final t in todos) {
    final d = parseDateKey(t.date);
    final inWeek = !d.isBefore(weekStart) && d.isBefore(weekEnd);
    if (inWeek) {
      weeklyTotal[(d.weekday - 1) % 7] += 1;
    }

    if (!t.completed) {
      if (t.priority == 'urgent' || t.priority == 'high') {
        urgentIncompleteCount += 1;
      }
      if (t.recurrence != 'none') {
        recurringActiveCount += 1;
      }
      if (t.date.compareTo(todayKey) >= 0) {
        upcomingIncompleteCount += 1;
      }
    } else {
      totalDone += 1;
      dailyDoneCounts[t.date] = (dailyDoneCounts[t.date] ?? 0) + 1;
      if (d.year == today.year && d.month == today.month) {
        monthDone += 1;
      }
      if (inWeek) {
        weekDone += 1;
        weeklyDone[(d.weekday - 1) % 7] += 1;
      }
    }

    for (final tag in t.tags) {
      tagBuckets.putIfAbsent(tag, () => <Todo>[]).add(t);
    }
  }

  int streak = 0;
  for (var i = 0; i < 400; i++) {
    final d = today.subtract(Duration(days: i));
    if ((dailyDoneCounts[dateKey(d)] ?? 0) > 0) {
      streak += 1;
    } else {
      break;
    }
  }

  // 최고 스트릭 계산
  int bestStreak = streak;
  if (dailyDoneCounts.isNotEmpty) {
    final sortedDays = dailyDoneCounts.keys.map(parseDateKey).toList()
      ..sort();
    int run = 1;
    for (var i = 1; i < sortedDays.length; i++) {
      final diff = sortedDays[i].difference(sortedDays[i - 1]).inDays;
      if (diff == 1) {
        run += 1;
        if (run > bestStreak) bestStreak = run;
      } else if (diff > 1) {
        run = 1;
      }
    }
    if (bestStreak < 1) bestStreak = 1;
  }

  final tagStats = tagBuckets.entries.map((e) {
    final sorted = List<Todo>.from(e.value)..sort(compareTodos);
    final done = sorted.where((t) => t.completed).length;
    return TagStat(
      tag: e.key,
      total: sorted.length,
      done: done,
      todos: sorted,
    );
  }).toList()
    ..sort((a, b) => b.total.compareTo(a.total));

  final totalCount = todos.length;
  final completionRate = totalCount == 0 ? 0.0 : totalDone / totalCount;

  return TodoStatsSummary(
    streak: streak,
    bestStreak: bestStreak,
    weekDone: weekDone,
    monthDone: monthDone,
    totalDone: totalDone,
    totalCount: totalCount,
    completionRate: completionRate,
    dailyDoneCounts: dailyDoneCounts,
    weeklyDone: weeklyDone,
    weeklyTotal: weeklyTotal,
    tagStats: tagStats,
    allTags: tagStats.map((s) => s.tag).toList(growable: false),
    urgentIncompleteCount: urgentIncompleteCount,
    recurringActiveCount: recurringActiveCount,
    upcomingIncompleteCount: upcomingIncompleteCount,
  );
});
