import '../core/day.dart';
import 'todo.dart';

/// 끝낸 일의 기록. 일정 날짜가 아니라 **실제로 끝낸 날**로 센다.
class Record {
  const Record({
    required this.doneByDay,
    required this.doneByHour,
    required this.doneByTag,
    required this.total,
    required this.streak,
    required this.bestStreak,
    required this.week,
    required this.lastWeekSoFar,
  });

  final Map<String, int> doneByDay;

  /// 끝낸 시각대별 수(0~23시). 완료 시각이 있는 항목만 들어간다.
  final List<int> doneByHour;
  final List<({String tag, int done})> doneByTag;
  final int total;
  final int streak;
  final int bestStreak;

  /// 이번 주 월~일.
  final List<int> week;
  /// 지난주 월요일부터 오늘과 같은 요일까지. 주 중간에 지난주 전체와 견주면 늘 적어 보인다.
  final int lastWeekSoFar;

  int get weekTotal => week.fold(0, (a, b) => a + b);
  int get timedTotal => doneByHour.fold(0, (a, b) => a + b);

  factory Record.of(List<Todo> todos, String today) {
    final byDay = <String, int>{};
    final byHour = List.filled(24, 0);
    final byTag = <String, int>{};
    var total = 0;
    for (final t in todos) {
      if (!t.completed) continue;
      total++;
      byDay[t.doneKey] = (byDay[t.doneKey] ?? 0) + 1;
      if (t.completedAt != null) byHour[t.completedAt!.hour]++;
      for (final tag in t.tags) {
        byTag[tag] = (byTag[tag] ?? 0) + 1;
      }
    }

    // 오늘 아직 끝낸 일이 없어도 어제까지의 연속은 살아 있다.
    var streak = 0;
    var cursor = (byDay[today] ?? 0) > 0 ? today : shiftKey(today, -1);
    while ((byDay[cursor] ?? 0) > 0) {
      streak++;
      cursor = shiftKey(cursor, -1);
    }

    var best = streak;
    var run = 0;
    DateTime? previous;
    for (final key in byDay.keys.toList()..sort()) {
      final d = tryParseDateKey(key);
      if (d == null) continue;
      run = previous != null && daysBetween(previous, d) == 1 ? run + 1 : 1;
      if (run > best) best = run;
      previous = d;
    }

    final monday = weekStartOf(parseDateKey(today));
    int on(int offset) => byDay[dateKey(addDays(monday, offset))] ?? 0;
    return Record(
      doneByDay: byDay,
      doneByHour: byHour,
      doneByTag: [
        for (final e in byTag.entries) (tag: e.key, done: e.value),
      ]..sort((a, b) => b.done.compareTo(a.done)),
      total: total,
      streak: streak,
      bestStreak: best,
      week: [for (var i = 0; i < 7; i++) on(i)],
      lastWeekSoFar: [
        for (var i = -7; i < parseDateKey(today).weekday - 7; i++) on(i),
      ].fold(0, (a, b) => a + b),
    );
  }
}
