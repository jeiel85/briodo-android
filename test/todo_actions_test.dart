import 'package:briodo/services/todo_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TodoActions.nextOccurrenceDate', () {
    String? next(String date, String recurrence) =>
        TodoActions.nextOccurrenceDate(date, recurrence);

    test('반복 없음·알 수 없는 값은 다음 날짜가 없다', () {
      expect(next('2026-05-10', 'none'), isNull);
      expect(next('2026-05-10', 'yearly'), isNull);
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
}
