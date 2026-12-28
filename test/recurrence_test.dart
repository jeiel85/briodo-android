import 'package:briodo/domain/recurrence.dart';
import 'package:briodo/domain/subtask.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  group('nextOccurrenceDate', () {
    String? next(String date, String recurrence) =>
        nextOccurrenceDate(date, recurrence);

    test('반복 없음·알 수 없는 값은 다음 날짜가 없다', () {
      expect(next('2026-05-10', 'none'), isNull);
      expect(next('2026-05-10', 'fortnightly'), isNull);
      expect(next('엉터리', 'daily'), isNull);
    });

    test('매일은 다음 날, 월·연 경계를 넘는다', () {
      expect(next('2026-05-10', 'daily'), '2026-05-11');
      expect(next('2026-05-31', 'daily'), '2026-06-01');
      expect(next('2026-12-31', 'daily'), '2027-01-01');
      expect(next('2028-02-28', 'daily'), '2028-02-29');
    });

    test('매일은 서머타임이 끝나는 날에도 같은 날짜를 다시 만들지 않는다', () {
      // 미국·유럽 서머타임 종료일. 기기 시간대가 그 지역이면 이 날은 25시간이다.
      expect(next('2026-11-01', 'daily'), '2026-11-02');
      expect(next('2026-10-25', 'daily'), '2026-10-26');
    });

    test('매주는 7일 뒤, 월·연 경계를 넘는다', () {
      expect(next('2026-05-10', 'weekly'), '2026-05-17');
      expect(next('2026-12-28', 'weekly'), '2027-01-04');
      expect(next('2026-10-29', 'weekly'), '2026-11-05');
    });

    test('매월은 같은 날, 연 경계를 넘는다', () {
      expect(next('2026-05-10', 'monthly'), '2026-06-10');
      expect(next('2026-12-15', 'monthly'), '2027-01-15');
    });

    test('매월은 다음 달에 그 날이 없으면 그 달의 마지막 날로 맞춘다', () {
      expect(next('2026-01-31', 'monthly'), '2026-02-28');
      expect(next('2028-01-31', 'monthly'), '2028-02-29');
      expect(next('2026-03-31', 'monthly'), '2026-04-30');
      expect(next('2026-01-29', 'monthly'), '2026-02-28');
      expect(next('2026-07-31', 'monthly'), '2026-08-31');
    });
  });
  test('평일마다는 주말을 건너뛴다', () {
    expect(nextOccurrenceDate('2026-05-14', 'weekdays'), '2026-05-15');
    expect(nextOccurrenceDate('2026-05-15', 'weekdays'), '2026-05-18');
    expect(nextOccurrenceDate('2026-05-16', 'weekdays'), '2026-05-18');
  });

  test('매년은 윤일을 평년의 마지막 날로 맞춘다', () {
    expect(nextOccurrenceDate('2028-02-29', 'yearly'), '2029-02-28');
  });

  group('nextOccurrence', () {
    test('31일 반복은 2월을 지나 다시 31일로 돌아온다', () {
      final jan = todo('a', '월세', date: '2026-01-31', recurrence: 'monthly');
      final feb = nextOccurrence(jan, '2026-01-31')!;
      final mar = nextOccurrence(feb, '2026-02-28')!;
      expect([feb.date, mar.date], ['2026-02-28', '2026-03-31']);
    });

    test('밀린 반복을 끝내면 지나간 날을 다시 만들지 않는다', () {
      final old = todo('a', '물주기', date: '2026-05-01', recurrence: 'daily');
      expect(nextOccurrence(old, '2026-05-13')!.date, '2026-05-13');
    });

    test('두 번 처리해도 같은 id가 나오고 하위 작업은 처음 상태다', () {
      final t = todo('a', '청소', recurrence: 'weekly', subtasks: const [
        Subtask(id: 's', text: '창문', completed: true),
      ]);
      final next = nextOccurrence(t, '2026-05-13')!;
      expect(next.id, nextOccurrence(t, '2026-05-13')!.id);
      expect(next.subtasks.single.completed, isFalse);
      expect(next.completed, isFalse);
    });

    test('종료일을 넘으면 더 만들지 않는다', () {
      final t = todo('a', '약', recurrence: 'daily').copyWith(recurrenceEnd: '2026-05-13');
      expect(nextOccurrence(t, '2026-05-13'), isNull);
    });
  });
}
