// 화면을 실제 글꼴로 그려 PNG로 남긴다. 눈으로 점검하거나 스토어 그림을 만들 때 쓴다.
//   flutter test tools/shots_test.dart --dart-define=OUT=<폴더>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:briodo/domain/subtask.dart';
import 'package:briodo/domain/todo.dart';
import 'package:briodo/features/onboarding/onboarding_screen.dart';
import 'package:briodo/features/settings/settings_screen.dart';
import 'package:briodo/features/shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/harness.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');

// Play는 9:16, 16:9 그림만 받는다. 1080×1920, 1920×1080으로 나온다.
const phone = Size(432, 768);
const phoneRatio = 2.5;
const tablet = Size(1280, 720);

List<Todo> sample(String lang) {
  final s = const {
    'ko': ['주간 보고서 초안', '치과 정기 검진', '엄마 생신 선물 주문', '저녁 러닝 5km', '세탁소에서 코트 찾기', '팀 회의', '전기요금 납부', '장보기', '여권 갱신 서류', '화분 물주기', '도서관 책 반납', '업무', '건강', '집안일', '우유', '달걀'],
    'en': ['Draft weekly report', 'Dentist checkup', 'Order mum’s birthday gift', 'Evening 5k run', 'Pick up coat', 'Team meeting', 'Pay electricity bill', 'Groceries', 'Passport renewal forms', 'Water the plants', 'Return library books', 'work', 'health', 'home', 'Milk', 'Eggs'],
    'ja': ['週報の下書き', '歯科の定期検診', '母の誕生日プレゼントを注文', '夜のランニング5km', 'コートを受け取る', 'チーム会議', '電気料金の支払い', '買い物', 'パスポート更新の書類', '鉢植えの水やり', '図書館の本を返す', '仕事', '健康', '家事', '牛乳', '卵'],
    'zh': ['周报初稿', '牙科定期检查', '订妈妈的生日礼物', '晚间跑步5公里', '取大衣', '团队会议', '缴电费', '买菜', '护照更新材料', '给植物浇水', '还图书馆的书', '工作', '健康', '家务', '牛奶', '鸡蛋'],
  }[lang]!;
  final items = [
    todo('1', s[0], time: '10:00', tags: [s[11]], doneAt: DateTime(2026, 5, 13, 10, 40)),
    todo('2', s[5], time: '13:30', tags: [s[11]], doneAt: DateTime(2026, 5, 13, 14, 5)),
    todo('3', s[1], time: '15:30', tags: [s[12]], reminder: 30, priority: 'high'),
    todo('4', s[2], priority: 'urgent'),
    todo('5', s[3], time: '19:00', tags: [s[12]], recurrence: 'weekly'),
    todo('6', s[7], time: '17:40', tags: [s[13]], subtasks: [
      Subtask(id: 'a', text: s[14], completed: true),
      Subtask(id: 'b', text: s[15]),
    ]),
    todo('7', s[4]),
    todo('8', s[6], date: '2026-05-11', tags: [s[13]]),
    todo('9', s[10], date: '2026-05-12'),
    todo('10', s[8], date: '2026-05-15', time: '11:00'),
    todo('11', s[9], date: '2026-05-16', tags: [s[13]], recurrence: 'weekly'),
    todo('12', s[5], date: '2026-05-18', time: '10:00', tags: [s[11]]),
    todo('13', s[0], date: '2026-05-20', time: '10:00', tags: [s[11]]),
    todo('14', s[3], date: '2026-05-20', time: '19:00', tags: [s[12]]),
  ];
  for (var i = 1; i < 130; i++) {
    final n = (i * 7 + i ~/ 3) % 5;
    for (var k = 0; k < n; k++) {
      final at = DateTime(2026, 5, 13 - i, const [9, 10, 11, 14, 16, 18, 21][(i + k * 3) % 7], 12);
      items.add(todo('h$i-$k', s[(i + k) % 11],
          date: '2026-01-01', tags: [s[11 + (i + k) % 3]], doneAt: at));
    }
  }
  return items;
}

void main() {
  final boundary = GlobalKey();

  setUpAll(() async {
    Future<void> font(String family, String path) async {
      final bytes = File(path).readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }

    await font('Pretendard', 'assets/fonts/PretendardVariable.ttf');
    final root = Platform.environment['FLUTTER_ROOT'] ??
        File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
    await font('MaterialIcons', '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    Directory(out).createSync(recursive: true);
  });

  Future<void> shot(WidgetTester tester, String name) async {
    final r = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await r.toImage(pixelRatio: tester.view.devicePixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  void scene(
    String name,
    Future<void> Function(WidgetTester) act, {
    String lang = 'ko',
    String mode = 'light',
    String color = 'emerald',
    Size size = phone,
    double ratio = phoneRatio,
    double scale = 1,
    Widget home = const AppShell(),
    bool empty = false,
  }) {
    testWidgets(name, (tester) async {
      debugDisableShadows = false;
      final prefs = await prefsWith(empty ? const [] : sample(lang), extra: {
        'app.locale': lang,
        'settings.themeMode': mode,
        'settings.accentTheme': color,
        'settings.fontScale': scale,
        // 배지 알림이 화면을 가리지 않게 미리 모두 받아 둔다.
        'achievements.unlocked': [
          for (final c in 'SCDWRTPNXEBKAFGHIJLMOQUVYZ'.split('')) for (var i = 1; i < 12; i++) '$c$i',
        ],
      });
      await pumpApp(tester, prefs,
          size: size, ratio: ratio, home: RepaintBoundary(key: boundary, child: home));
      await act(tester);
      await tester.pump(const Duration(milliseconds: 900));
      await shot(tester, name);
      debugDisableShadows = true;
      await settleTimers(tester);
    });
  }

  Future<void> tab(WidgetTester t, IconData icon) async {
    await t.tap(find.byIcon(icon).first);
    await t.pumpAndSettle();
  }

  scene('day', (_) async {});
  scene('day_dark', (_) async {}, mode: 'dark');
  scene('day_en', (_) async {}, lang: 'en', color: 'coral');
  scene('day_ja', (_) async {}, lang: 'ja', color: 'indigo');
  scene('day_zh', (_) async {}, lang: 'zh', color: 'ocean');
  scene('day_empty', (_) async {}, empty: true);
  scene('day_big_text', (_) async {}, scale: 1.25, size: const Size(340, 720));
  scene('plan', (t) => tab(t, Icons.calendar_month_outlined));
  scene('plan_dark', (t) => tab(t, Icons.calendar_month_outlined), mode: 'dark');
  scene('library', (t) => tab(t, Icons.inbox_outlined));
  scene('record', (t) => tab(t, Icons.bar_chart_outlined));
  scene('record_long', (t) => tab(t, Icons.bar_chart_outlined), size: const Size(390, 1700));
  scene('record_dark', (t) => tab(t, Icons.bar_chart_outlined), mode: 'dark');
  scene('tablet_day', (_) async {}, size: tablet, ratio: 1.5);
  scene('tablet_plan', (t) => tab(t, Icons.calendar_month_outlined), size: tablet, ratio: 1.5);
  scene('settings', (_) async {}, home: const SettingsScreen());
  scene('settings_dark', (_) async {},
      home: const SettingsScreen(), mode: 'dark', size: const Size(390, 1500));
  scene('onboarding', (t) => t.pump(const Duration(seconds: 3)), home: OnboardingScreen(onDone: () {}));

  // 입력 시트는 앱 전체를 찍어야 보이므로 화면째 찍는다.
  for (final (name, mode, icon) in [
    ('compose', 'light', null),
    ('compose_time', 'light', Icons.schedule_rounded),
    ('compose_date', 'dark', Icons.calendar_today_rounded),
  ]) {
    testWidgets(name, (tester) async {
      final prefs = await prefsWith(sample('ko'), extra: {'settings.themeMode': mode});
      await pumpApp(tester, prefs, size: phone, ratio: phoneRatio, home: const AppShell());
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '금요일 오후 4시 반 치과 예약 !! #건강');
      await tester.pumpAndSettle();
      if (icon != null) {
        await tester.tap(find.byIcon(icon).first);
        await tester.pumpAndSettle();
      }
      await tester.pump(const Duration(milliseconds: 900));
      await tester.runAsync(() async {
        final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image = await layer.toImage(Offset.zero & phone * phoneRatio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 7));
    });
  }
}
