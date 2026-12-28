import '../core/day.dart';
import 'todo.dart';

const recurrenceKinds = [
  'none',
  'daily',
  'weekdays',
  'weekly',
  'monthly',
  'yearly',
];

/// [date] 다음에 오는 반복 날짜. 반복이 없거나 알 수 없으면 null.
///
/// 다음 달에 그 날이 없으면(1월 31일 → 2월) 그 달의 마지막 날로 맞추고, [anchor]가 있으면
/// 그다음 달에는 다시 원래 날(31일)로 돌아온다.
String? nextOccurrenceDate(String date, String recurrence, {int anchor = 0}) {
  final base = tryParseDateKey(date);
  if (base == null) return null;
  final day = anchor > 0 ? anchor : base.day;
  DateTime clamped(int year, int month) {
    final last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > last ? last : day);
  }

  switch (recurrence) {
    case 'daily':
      return dateKey(addDays(base, 1));
    case 'weekdays':
      final step = switch (base.weekday) {
        DateTime.friday => 3,
        DateTime.saturday => 2,
        _ => 1,
      };
      return dateKey(addDays(base, step));
    case 'weekly':
      return dateKey(addDays(base, 7));
    case 'monthly':
      return dateKey(clamped(base.year, base.month + 1));
    case 'yearly':
      return dateKey(clamped(base.year + 1, base.month));
    default:
      return null;
  }
}

/// [todo]를 완료했을 때 이어서 만들 항목. 더 이어지지 않으면 null.
///
/// 밀린 반복을 끝냈을 때 지나간 날짜를 하나씩 다시 만들지 않도록 [today] 이후 첫 날짜로 건너뛴다.
/// id는 원래 항목과 날짜로 정해지므로, 완료를 두 번 처리해도 같은 항목이 하나만 생긴다.
Todo? nextOccurrence(Todo todo, String today) {
  if (!todo.isRecurring) return null;
  final anchored = todo.recurrence == 'monthly' || todo.recurrence == 'yearly';
  final anchor = !anchored
      ? 0
      : todo.recurrenceAnchor > 0
          ? todo.recurrenceAnchor
          : parseDateKey(todo.date).day;

  String? next = nextOccurrenceDate(todo.date, todo.recurrence, anchor: anchor);
  while (next != null && next.compareTo(today) < 0) {
    next = nextOccurrenceDate(next, todo.recurrence, anchor: anchor);
  }
  if (next == null) return null;
  if (todo.recurrenceEnd.isNotEmpty && next.compareTo(todo.recurrenceEnd) > 0) {
    return null;
  }
  final root = todo.id.split('~').first;
  return todo
      .copyWith(
        id: '$root~${next.replaceAll('-', '')}',
        date: next,
        recurrenceAnchor: anchor,
        subtasks: [for (final s in todo.subtasks) s.copyWith(completed: false)],
      )
      .withCompletion(null);
}
