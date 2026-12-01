import 'package:briodo/l10n/app_localizations.dart';
import 'package:briodo/providers/app_settings_provider.dart';
import 'package:briodo/providers/auth_provider.dart';
import 'package:briodo/providers/todos_provider.dart';
import 'package:briodo/theme.dart';
import 'package:briodo/widgets/main_shell.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestApp({
    required SharedPreferences prefs,
    ThemeMode themeMode = ThemeMode.dark,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStateProvider.overrideWith((_) => Stream<User?>.value(null)),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final accent = ref.watch(
            appSettingsProvider.select((s) => s.accentTheme),
          );
          return MaterialApp(
            theme: AppTheme.light(accent: accent),
            darkTheme: AppTheme.dark(accent: accent),
            themeMode: themeMode,
            locale: const Locale('ko'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const MainShell(),
          );
        },
      ),
    );
  }

  group('LocalTodosRepository optimistic & bulk tests', () {
    test('add emits immediately before persistence timer and bulkUpdateDate updates all', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalTodosRepository(prefs);

      final emissions = <int>[];
      final sub = repo.watch().listen((list) => emissions.add(list.length));

      await Future<void>.delayed(Duration.zero);
      final id1 = await repo.add(text: '밀린 일 1', date: '2026-05-20');
      final id2 = await repo.add(text: '밀린 일 2', date: '2026-05-21');
      await Future<void>.delayed(Duration.zero);

      expect(emissions, containsAllInOrder([0, 1, 2]));

      await repo.bulkUpdateDate([id1, id2], '2026-05-26');
      final snap = await repo.snapshot();
      expect(snap.every((t) => t.date == '2026-05-26'), isTrue);

      await sub.cancel();
      // 120ms debounce timer flush wait
      await Future<void>.delayed(const Duration(milliseconds: 160));
    });
  });

  group('BrioDo Renewal UI smoke & flow tests', () {
    testWidgets('Phone Light/Dark render, tab switching, quick add & toggle',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp(prefs: prefs, themeMode: ThemeMode.dark));
      await tester.pumpAndSettle();

      // 홈 화면 기본 요소 확인
      expect(find.text('BrioDo'), findsOneWidget);
      expect(find.text('오늘 일정이 비어 있어요'), findsOneWidget);

      // + 버튼으로 스마트 컴포저 열기
      await tester.tap(find.byIcon(Icons.add_rounded).last);
      await tester.pumpAndSettle();

      // 자연어 입력: "오늘 오후 3시 치과 !! #건강"
      await tester.enterText(
        find.byType(TextField).first,
        '오늘 오후 3시 치과 !! #건강',
      );
      await tester.pump();

      // 자동 인식 프리뷰 및 퀵 필 동기화 확인
      expect(find.text('자동 인식'), findsOneWidget);
      expect(find.text('15:00'), findsNWidgets(2));
      expect(find.text('높음'), findsNWidgets(2));

      // 저장 버튼 탭
      await tester.tap(find.widgetWithText(FilledButton, '할 일 추가'));
      await tester.pumpAndSettle();

      // 정제된 제목('치과')이 홈 리스트에 표시되는지 확인
      expect(find.text('치과'), findsOneWidget);

      // 좌측 스와이프 삭제 후 실행 취소(Undo) 복구 검증 (언마운트된 타일 ref 비의존)
      await tester.drag(find.text('치과'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('치과'), findsNothing);
      expect(find.text('실행 취소'), findsOneWidget);
      await tester.tap(find.text('실행 취소'));
      await tester.pumpAndSettle();
      expect(find.text('치과'), findsOneWidget);

      // 탭 전환: 전체 -> 컬렉션 -> 성장 -> 오늘
      await tester.tap(find.text('전체'));
      await tester.pumpAndSettle();
      expect(find.text('전체 보기'), findsOneWidget);
      expect(find.text('치과'), findsOneWidget);

      await tester.tap(find.text('컬렉션'));
      await tester.pumpAndSettle();
      expect(find.text('스마트 컬렉션'), findsOneWidget);
      expect(find.text('건강'), findsOneWidget);

      await tester.tap(find.text('성장'));
      await tester.pumpAndSettle();
      expect(find.text('활동 통계'), findsOneWidget);
      expect(find.text('업적 배지'), findsOneWidget);

      // 업적 배지 서브탭 전환
      await tester.tap(find.text('업적 배지'));
      await tester.pumpAndSettle();
      expect(find.text('업적 달성률'), findsOneWidget);

      // 설정 화면 열기 및 액센트 테마 변경
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('외관 & 브랜드 컬러'), findsOneWidget);
      await tester.tap(find.text('세이지'));
      await tester.pumpAndSettle();

      // 120ms 디바운스 타이머 정리 대기
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('Tablet split view renders without overflow in Light mode',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(960, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
          buildTestApp(prefs: prefs, themeMode: ThemeMode.light));
      await tester.pumpAndSettle();

      expect(find.text('BrioDo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
