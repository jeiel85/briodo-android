import 'dart:ui' show Tristate;

import 'package:briodo/data/todos_repository.dart';
import 'package:briodo/features/day/day_ruler.dart';
import 'package:briodo/features/day/todo_row.dart';
import 'package:briodo/features/onboarding/onboarding_screen.dart';
import 'package:briodo/features/settings/settings_screen.dart';
import 'package:briodo/features/shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/harness.dart';

Finder row(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(TodoRow));

Future<void> compose(WidgetTester tester, String text) async {
  await tester.tap(find.byTooltip('할 일 추가'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, text);
  await tester.pumpAndSettle();
}

Future<List<String>> stored(SharedPreferences prefs) async =>
    [for (final t in await LocalTodosRepository(prefs).snapshot()) '${t.date} ${t.time} ${t.text}'];

void main() {
  testWidgets('문장으로 적으면 읽은 값이 칩과 버튼에 보이고, 다듬은 제목으로 저장된다', (tester) async {
    final prefs = await prefsWith(const []);
    await pumpApp(tester, prefs, home: const AppShell());
    expect(find.text('오늘은 할 일이 없어요'), findsOneWidget);

    await compose(tester, '오늘 오후 3시 치과 !! #건강');
    expect(find.text('15:00'), findsOneWidget);
    expect(find.text('높음'), findsOneWidget);
    expect(find.text('건강'), findsOneWidget);
    await tester.tap(find.text('오늘 15:00에 추가'));
    await tester.pumpAndSettle();

    expect(row('치과'), findsOneWidget);
    expect(await stored(prefs), ['2026-05-13 15:00 치과']);
    await settleTimers(tester);
  });

  testWidgets('잘못 읽은 날짜는 칩에서 되돌리면 제목에 남는다', (tester) async {
    final prefs = await prefsWith(const []);
    await pumpApp(tester, prefs, home: const AppShell());
    await compose(tester, '내일 신문 읽기');
    expect(find.text('내일에 추가'), findsOneWidget);
    await tester.tap(find.byTooltip('지우기').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('오늘에 추가'));
    await tester.pumpAndSettle();
    expect(await stored(prefs), ['2026-05-13  내일 신문 읽기']);
    await settleTimers(tester);
  });

  testWidgets('쓰던 글이 있으면 닫기 전에 묻는다', (tester) async {
    await pumpApp(tester, await prefsWith(const []), home: const AppShell());
    await compose(tester, '쓰다 만 글');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('적던 내용을 버릴까요?'), findsOneWidget);
    await tester.tap(find.text('계속 쓰기'));
    await tester.pumpAndSettle();
    expect(find.text('쓰다 만 글'), findsOneWidget);
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('버리기'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await settleTimers(tester);
  });

  testWidgets('입력창의 눈금자를 끌어 시각을 정한다', (tester) async {
    final prefs = await prefsWith(const []);
    await pumpApp(tester, prefs, home: const AppShell());
    await compose(tester, '산책');
    await tester.tap(find.text('시각'));
    await tester.pumpAndSettle();
    final ruler = tester.getRect(find.byType(DayRuler).last);
    await tester.tapAt(ruler.center);
    await tester.pumpAndSettle();
    await tester.tap(find.text('오늘 12:00에 추가'));
    await tester.pumpAndSettle();
    expect(await stored(prefs), ['2026-05-13 12:00 산책']);
    await settleTimers(tester);
  });

  testWidgets('끝낸 줄은 잠깐 머물다 아래로 내려가고, 실행 취소하면 돌아온다', (tester) async {
    final prefs = await prefsWith([todo('1', '치과', time: '15:00'), todo('2', '산책')]);
    await pumpApp(tester, prefs, home: const AppShell());
    await tester.tap(find.descendant(of: row('치과'), matching: find.byType(BrioCheck)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(row('치과'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(row('치과'), findsNothing);
    expect(find.text('끝낸 일 1'), findsOneWidget);
    await tester.tap(find.text('실행 취소'));
    await tester.pumpAndSettle();
    expect(row('치과'), findsOneWidget);
    await settleTimers(tester);
  });

  testWidgets('왼쪽으로 밀면 내일로, 삭제는 편집창에서 하고 둘 다 되돌릴 수 있다', (tester) async {
    final prefs = await prefsWith([todo('1', '치과')]);
    await pumpApp(tester, prefs, home: const AppShell());
    await tester.drag(find.text('치과'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(await stored(prefs), ['2026-05-14  치과']);
    await tester.tap(find.text('실행 취소'));
    await tester.pumpAndSettle();
    expect(row('치과'), findsOneWidget);

    await tester.tap(find.text('치과'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('삭제'));
    await tester.pumpAndSettle();
    expect(row('치과'), findsNothing);
    await tester.tap(find.text('실행 취소'));
    await tester.pumpAndSettle();
    expect(row('치과'), findsOneWidget);
    await settleTimers(tester);
  });

  testWidgets('반복하는 일을 끝내면 다음 것이 생기고, 완료를 풀면 거둔다', (tester) async {
    final prefs = await prefsWith([todo('1', '물주기', recurrence: 'daily')]);
    await pumpApp(tester, prefs, home: const AppShell());
    Future<void> check() async {
      await tester.tap(find.byType(BrioCheck).first);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    await check();
    expect(await stored(prefs), ['2026-05-13  물주기', '2026-05-14  물주기']);
    await check();
    expect(await stored(prefs), ['2026-05-13  물주기']);
    await settleTimers(tester);
  });

  testWidgets('다음 반복에 메모를 적었으면 완료를 풀어도 지우지 않는다', (tester) async {
    final original = todo('1', '물주기', recurrence: 'daily').withCompletion(testNow);
    final next = todo('1~20260514', '물주기',
        date: '2026-05-14', recurrence: 'daily', note: '비료도');
    final prefs = await prefsWith([original, next]);
    await pumpApp(tester, prefs, home: const AppShell());
    await tester.tap(find.byType(BrioCheck).first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(await stored(prefs), ['2026-05-13  물주기', '2026-05-14  물주기']);
    await settleTimers(tester);
  });

  testWidgets('매월 31일이라고 적으면 기준일 31이 함께 저장된다', (tester) async {
    final prefs = await prefsWith(const []);
    await pumpApp(tester, prefs, home: const AppShell());
    await compose(tester, '매월 31일 월세');
    await tester.tap(find.textContaining('에 추가').last);
    await tester.pumpAndSettle();
    expect(prefs.getString('todos.local.v1'), contains('"recurrenceAnchor":31'));
    await settleTimers(tester);
  });

  testWidgets('첫 화면도 상태바와 아래 막대를 비워 화면 색을 끝까지 채운다', (tester) async {
    await pumpApp(tester, await prefsWith(const []), home: OnboardingScreen(onDone: () {}));
    final style = SystemChrome.latestStyle!;
    expect((style.statusBarColor, style.systemNavigationBarColor),
        (Colors.transparent, Colors.transparent));
  });

  testWidgets('지난 날에 남은 일을 한 번에 오늘로 옮긴다', (tester) async {
    final prefs = await prefsWith([
      todo('1', '납부', date: '2026-05-10'),
      todo('2', '반납', date: '2026-05-12'),
    ]);
    await pumpApp(tester, prefs, home: const AppShell());
    await tester.tap(find.text('오늘로'));
    await tester.pumpAndSettle();
    expect(row('납부'), findsOneWidget);
    expect(row('반납'), findsOneWidget);
    await settleTimers(tester);
  });

  testWidgets('편집: 제목을 고쳐도 문장을 다시 해석하지 않고 하위 작업이 저장된다', (tester) async {
    final prefs = await prefsWith([todo('1', '회의', time: '10:00')]);
    await pumpApp(tester, prefs, home: const AppShell());
    await tester.tap(find.text('회의'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '내일 3시 회의 준비');
    await tester.enterText(find.widgetWithText(TextField, '하위 작업 추가'), '자료 인쇄');
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    final t = (await LocalTodosRepository(prefs).snapshot()).single;
    expect((t.text, t.date, t.time), ('내일 3시 회의 준비', '2026-05-13', '10:00'));
    expect(t.subtasks.single.text, '자료 인쇄');
    await settleTimers(tester);
  });

  testWidgets('네 화면을 오가고 뒤로 가면 오늘로 돌아온다', (tester) async {
    await pumpApp(
      tester,
      await prefsWith([todo('1', '치과', tags: ['건강']), todo('2', '끝난 일', doneAt: testNow)]),
      home: const AppShell(),
    );
    await tester.tap(find.text('달력'));
    await tester.pumpAndSettle();
    expect(find.text('2026년 5월'), findsOneWidget);
    await tester.tap(find.text('모음').last);
    await tester.pumpAndSettle();
    expect(row('끝난 일'), findsNothing);
    await tester.enterText(find.byType(TextField), '끝난');
    await tester.pumpAndSettle();
    expect(row('끝난 일'), findsOneWidget);
    expect(row('치과'), findsNothing);
    await tester.tap(find.text('기록'));
    await tester.pumpAndSettle();
    expect(find.text('이번 주에 끝낸 일'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('5월 수요일'), findsOneWidget);
    await settleTimers(tester);
  });

  for (final (name, size) in const [
    ('작은 폰', Size(320, 568)),
    ('가로로 눕힌 폰', Size(740, 360)),
    ('접는 폰', Size(840, 720)),
    ('태블릿', Size(1200, 800)),
  ]) {
    testWidgets('$name에서 큰 글자로도 넘치지 않는다', (tester) async {
      final prefs = await prefsWith([
        todo('1', '아주 긴 제목이 들어간 할 일도 줄을 바꾸며 자리를 지켜야 한다', time: '15:00',
            tags: ['긴태그이름', '건강', '업무'], reminder: 30, recurrence: 'weekly', priority: 'urgent'),
        todo('2', '끝낸 일', doneAt: testNow),
        todo('3', '지난 일', date: '2026-05-01'),
      ], extra: {'settings.fontScale': 1.25});
      await pumpApp(tester, prefs, size: size, home: const AppShell());
      for (final icon in [
        Icons.calendar_month_outlined,
        Icons.inbox_outlined,
        Icons.bar_chart_outlined,
        Icons.today_outlined,
      ]) {
        await tester.ensureVisible(find.byIcon(icon).first);
        await tester.tap(find.byIcon(icon).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byTooltip('할 일 추가').first);
      await tester.pumpAndSettle();
      for (final chip in ['오늘', '시각', '우선순위', '알림', '반복', '태그', '메모·하위 작업']) {
        final target = find.descendant(of: find.byType(BottomSheet), matching: find.text(chip)).first;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: chip);
      }
      await settleTimers(tester);
    });
  }

  for (final lang in ['ko', 'en', 'ja', 'zh']) {
    testWidgets('설정과 첫 화면이 $lang로 그려진다', (tester) async {
      final prefs = await prefsWith(const [], extra: {'app.locale': lang, 'onboarding.done': false});
      await pumpApp(tester, prefs, size: const Size(360, 700), home: const SettingsScreen());
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('설정에서 개인정보처리방침을 열고, 열 수 없으면 주소를 보여 준다', (tester) async {
    final opened = <Object?>[];
    var works = true;
    const channel = MethodChannel('app.briodo/links');
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (call) async {
        opened.add(call.arguments);
        return works;
      });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await pumpApp(tester, await prefsWith(const []), home: const SettingsScreen());
    await tester.scrollUntilVisible(find.text('개인정보처리방침'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();
    expect(opened, ['https://jeiel85.github.io/briodo-android/privacy-policy.html']);
    expect(find.textContaining('https://'), findsNothing);

    works = false;
    await tester.tap(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();
    expect(find.textContaining('privacy-policy.html'), findsOneWidget);
    await settleTimers(tester);
  });

  testWidgets('화면 읽기: 줄마다 완료 여부를 읽고 끝낼 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, await prefsWith([todo('1', '치과')]), home: const AppShell());
    final node = tester.getSemantics(find.byType(BrioCheck));
    expect(node.label, '치과');
    expect(node.flagsCollection.isChecked.toString(), endsWith('isFalse'));
    expect(node.flagsCollection.isSelected, Tristate.none);
    handle.dispose();
    await settleTimers(tester);
  });
}
