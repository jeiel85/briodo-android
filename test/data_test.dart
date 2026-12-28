import 'dart:convert';

import 'package:briodo/data/todos_repository.dart';
import 'package:briodo/domain/record.dart';
import 'package:briodo/domain/subtask.dart';
import 'package:briodo/features/library/library_screen.dart';
import 'package:briodo/l10n/app_localizations_ko.dart';
import 'package:briodo/providers/app_settings_provider.dart';
import 'package:briodo/providers/todo_actions.dart';
import 'package:briodo/providers/todos_provider.dart';
import 'package:briodo/services/calendar_sync_service.dart';
import 'package:briodo/services/home_widget_service.dart';
import 'package:briodo/services/notifications_service.dart';
import 'package:briodo/services/todo_parser.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('기기 저장소', () {
    test('바꾸면 바로 흘러나오고 다시 열어도 남아 있다', () async {
      final prefs = await prefsWith(const []);
      final repo = LocalTodosRepository(prefs);
      final seen = <int>[];
      final sub = repo.watch().listen((l) => seen.add(l.length));
      repo
        ..put(todo('1', '하나', note: '메모', subtasks: const [Subtask(id: 's', text: '세부')]))
        ..put(todo('2', '둘', recurrence: 'weekly', reminder: 30))
        ..delete('1');
      await Future<void>.delayed(Duration.zero);
      expect(seen, [0, 1, 2, 1]);
      await repo.flush();
      await sub.cancel();

      final again = await LocalTodosRepository(prefs).snapshot();
      expect(again.single.text, '둘');
      expect(again.single.recurrence, 'weekly');
      expect(again.single.reminderOffset, 30);
    });

    test('2.1.0이 저장한 형식을 그대로 읽는다', () async {
      SharedPreferences.setMockInitialValues({
        LocalTodosRepository.storageKey: jsonEncode([
          {
            'id': 'local-1', 'uid': '', 'text': '치과', 'description': '', 'date': '2026-05-13',
            'time': '15:00', 'tags': ['건강'], 'priority': 'high', 'completed': true,
            'createdAt': 1770000000000, 'reminderOffset': 10, 'subtasks': <Object>[],
            'recurrence': 'none', 'recurrenceEnd': '',
          },
        ]),
      });
      final t = (await LocalTodosRepository(await SharedPreferences.getInstance()).snapshot()).single;
      expect((t.text, t.time, t.priority, t.completed, t.reminderOffset), ('치과', '15:00', 'high', true, 10));
      expect(t.doneKey, '2026-05-13');
    });

    test('깨진 항목은 건너뛰고 원본을 따로 남긴다', () async {
      final raw = jsonEncode([todo('1', '성한 것').toJson(), 3, {'text': 'id 없음'}]);
      SharedPreferences.setMockInitialValues({LocalTodosRepository.storageKey: raw});
      final prefs = await SharedPreferences.getInstance();
      expect((await LocalTodosRepository(prefs).snapshot()).single.text, '성한 것');
      expect(prefs.getString(LocalTodosRepository.damagedKey), raw);
    });

    test('통째로 깨졌어도 덮어쓰기 전에 원본을 남긴다', () async {
      SharedPreferences.setMockInitialValues({LocalTodosRepository.storageKey: '[{"id":"1",'});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalTodosRepository(prefs)..put(todo('9', '새 일'));
      await repo.flush();
      expect(prefs.getString(LocalTodosRepository.damagedKey), '[{"id":"1",');
    });
  });

  group('기록', () {
    test('일정 날짜가 아니라 끝낸 날로 세고, 지난주는 같은 요일까지만 견준다', () {
      final r = Record.of([
        todo('1', 'a', date: '2026-05-01', doneAt: DateTime(2026, 5, 13, 9)),
        todo('2', 'b', doneAt: DateTime(2026, 5, 12, 21)),
        todo('3', 'c', date: '2026-05-11', legacyDone: true),
        todo('4', 'd', doneAt: DateTime(2026, 5, 6, 9)), // 지난주 수요일
        todo('5', 'e', doneAt: DateTime(2026, 5, 8, 9)), // 지난주 금요일
        todo('6', 'f'),
      ], '2026-05-13');
      expect(r.week, [1, 1, 1, 0, 0, 0, 0]);
      expect(r.lastWeekSoFar, 1);
      expect(r.streak, 3);
      expect(r.total, 5);
      expect(r.timedTotal, 4);
      expect(r.doneByHour[9], 3);
    });

    test('오늘 끝낸 일이 없어도 어제까지의 연속은 이어진다', () {
      final r = Record.of([
        todo('1', 'a', doneAt: DateTime(2026, 5, 12, 9)),
        todo('2', 'b', doneAt: DateTime(2026, 5, 11, 9)),
      ], '2026-05-13');
      expect(r.streak, 2);
    });
  });

  group('알림 계획', () {
    const settings = AppSettings(allDayReminderHour: 8, allDayReminderMinute: 30);

    test('지난 것·끝낸 것·끈 것은 빼고 시각에 맞춘다', () {
      final plan = NotificationsService.plan([
        todo('soon', 'a', time: '15:00', reminder: 30),
        todo('past', 'b', time: '14:30', reminder: 30),
        todo('off', 'c', time: '18:00'),
        todo('done', 'd', time: '18:00', reminder: 0, doneAt: testNow),
        todo('allday', 'e', date: '2026-05-14', reminder: 0),
        todo('early', 'f', date: '2026-05-14', time: '00:10', reminder: 1440),
      ], settings, testNow);
      expect({for (final e in plan.entries) e.key: e.value.when}, {
        'soon': DateTime(2026, 5, 13, 14, 30),
        'allday': DateTime(2026, 5, 14, 8, 30),
      });
    });

    test('안드로이드 한도를 넘지 않게 가까운 200개만 건다', () {
      final plan = NotificationsService.plan([
        for (var i = 0; i < 300; i++)
          todo('$i', 'x', date: '2026-06-01', time: '10:00', reminder: 0).copyWith(
            date: '20${27 + i ~/ 28}-01-${(i % 28 + 1).toString().padLeft(2, '0')}',
          ),
      ], settings, testNow);
      expect(plan.length, 200);
      expect(plan.containsKey('0'), isTrue);
      expect(plan.containsKey('299'), isFalse);
    });
  });

  test('캘린더 일정: 시각이 있으면 시각대로, 없으면 하루 종일이고 끝은 다음 날이다', () {
    final timed = CalendarSyncService.toEvent(todo('1', '회의', time: '23:30'))!;
    expect(timed.start!.dateTime!.toLocal(), DateTime(2026, 5, 13, 23, 30));
    expect(timed.end!.dateTime!.isAfter(timed.start!.dateTime!), isTrue);
    final allDay = CalendarSyncService.toEvent(todo('2', '휴가', date: '2026-05-31'))!;
    expect(allDay.end!.date!.difference(allDay.start!.date!).inDays, 1);
  });

  test('홈 위젯에는 날짜별로 남은 일만 넘긴다', () {
    final data = jsonDecode(HomeWidgetService.payload({
      '2026-05-13': [todo('1', '가', time: '09:00'), todo('2', '나', doneAt: testNow)],
      '2026-05-14': [for (var i = 0; i < 9; i++) todo('t$i', '$i')],
      '2026-05-12': [todo('3', '지난 일')],
    }, '2026-05-13', AppLocalizationsKo())) as Map<String, dynamic>;
    final days = data['days'] as Map<String, dynamic>;
    expect(days.keys, ['2026-05-13', '2026-05-14']);
    expect(days['2026-05-13'], {'count': 1, 'items': [['09:00', '가']]});
    expect((days['2026-05-14'] as Map)['count'], 9);
    expect(((days['2026-05-14'] as Map)['items'] as List).length, 6);
  });

  test('모음: 낱말을 모두 담은 일을 메모·태그·하위 작업까지 찾는다', () {
    final list = [
      todo('1', '치과 예약', tags: ['건강']),
      todo('2', '장보기', note: '치과 옆 마트'),
      todo('3', '청소', subtasks: const [Subtask(id: 's', text: '창문')], doneAt: testNow),
    ];
    List<String> ids(String q, [LibraryFilter f = LibraryFilter.all]) =>
        [for (final t in filterTodos(list, query: q, filter: f)) t.id];
    expect(ids('치과'), unorderedEquals(['1', '2']));
    expect(ids('치과 #건강'), ['1']);
    expect(ids('창문'), ['3']);
    expect(ids('', LibraryFilter.open), unorderedEquals(['1', '2']));
  });

  test('계정이 바뀐 뒤의 실행 취소는 다른 저장소에 쓰지 않는다', () async {
    final item = todo('1', '치과');
    final first = LocalTodosRepository(await prefsWith([item]));
    final other = LocalTodosRepository(await prefsWith(const []));
    var active = first;
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      nowProvider.overrideWith(FixedNow.new),
      todosRepositoryProvider.overrideWith((_) => active),
    ]);
    addTearDown(container.dispose);

    final undo = container.read(todoActionsProvider).delete(item);
    expect(await first.snapshot(), isEmpty);
    active = other;
    container.invalidate(todosRepositoryProvider);
    undo();
    expect(await other.snapshot(), isEmpty);

    active = first;
    container.invalidate(todosRepositoryProvider);
    undo();
    expect((await first.snapshot()).single.text, '치과');
  });

  group('문장에서 읽은 자리', () {
    ParsedTodoResult read(String s, {Set<SpanKind> ignore = const {}}) =>
        TodoParser.parse(s, baseDate: testNow, ignore: ignore);

    test('나란한 시각 표현은 한 자리로 잇는다', () {
      const text = '금요일 오후 4시 반 치과 !! #건강';
      final r = read(text);
      expect([for (final s in r.spans) (text.substring(s.start, s.end), s.kind)], [
        ('금요일', SpanKind.date),
        ('오후 4시 반', SpanKind.time),
        ('!!', SpanKind.priority),
        ('#건강', SpanKind.tag),
      ]);
      expect((r.cleanedText, r.date, r.time), ('치과', DateTime(2026, 5, 15), '16:30'));
    });

    test('되돌린 종류는 제목에 글자 그대로 남는다', () {
      final r = read('내일 신문 읽기', ignore: {SpanKind.date});
      expect((r.date, r.cleanedText), (null, '내일 신문 읽기'));
    });

    test('짧은 달에 적은 매월 31일도 말한 날을 잃지 않는다', () {
      final r = TodoParser.parse('매월 31일 월세', baseDate: DateTime(2026, 2, 10));
      expect((r.date, r.dayOfMonth), (DateTime(2026, 2, 28), 31));
    });

    test('반복·며칠 뒤·몇 시간 뒤와 네 언어', () {
      expect(read('매일 약 먹기').recurrence, 'daily');
      expect(read('3일 뒤 택배').date, DateTime(2026, 5, 16));
      expect((read('2시간 뒤 전화').time, read('2시간 뒤 전화').cleanedText), ('16:20', '전화'));
      expect((read('Dentist tomorrow 3pm').date, read('Dentist tomorrow 3pm').time),
          (DateTime(2026, 5, 14), '15:00'));
      expect((read('明日15時に歯医者').date, read('明日15時に歯医者').time),
          (DateTime(2026, 5, 14), '15:00'));
      expect((read('明天下午3点看牙').date, read('明天下午3点看牙').time),
          (DateTime(2026, 5, 14), '15:00'));
    });
  });
}
