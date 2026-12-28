import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../providers/achievements_provider.dart';
import '../../providers/todos_provider.dart';
import '../../services/notifications_service.dart';
import '../compose/compose_sheet.dart';
import '../day/day_screen.dart';
import '../library/library_screen.dart';
import '../plan/plan_screen.dart';
import '../record/record_screen.dart';
import 'device_sync.dart';

/// 네 화면과 추가 버튼. 폰에서는 아래, 넓은 화면에서는 왼쪽에 둔다.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WidgetsBindingObserver {
  late int _tab = widget.initialTab;
  late final _visited = {_tab};
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subs
      ..add(NotificationsService.instance.opened.listen(_openTodo))
      ..add(ref.read(achievementsProvider.notifier).unlockStream.listen((defs) {
        if (!mounted) return;
        notify(
          context,
          defs.length == 1
              ? context.l.badgeNew(defs.single.name.forLocale(context.localeName))
              : context.l.badgesNew(defs.length),
          // 방금 한 일의 '실행 취소'를 밀어내지 않는다.
          wait: true,
        );
      }));
    unawaited(_handleLaunch());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(nowProvider.notifier).refresh();
  }

  /// 알림이나 홈 위젯을 눌러 들어왔으면 그 자리로 보낸다.
  Future<void> _handleLaunch() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      _subs.add(HomeWidget.widgetClicked.listen(_openLink));
      _openLink(await HomeWidget.initiallyLaunchedFromHomeWidget());
    } on MissingPluginException {
      // 위젯이 없는 환경(테스트).
    }
    final id = await NotificationsService.instance.launchedFrom();
    if (id != null && id.isNotEmpty) await _openTodo(id);
  }

  void _openLink(Uri? uri) {
    if (uri == null || !mounted) return;
    ref.read(dayPickerProvider).backToToday();
    _select(0);
    if (uri.host == 'add') _compose();
  }

  Future<void> _openTodo(String id) async {
    final todos = await ref.read(todosStreamProvider.future);
    if (!mounted) return;
    final todo = todos.where((t) => t.id == id).firstOrNull;
    if (todo == null) return;
    ref.read(dayPickerProvider).select(todo.date);
    _select(0);
    unawaited(openComposer(context, edit: todo));
  }

  void _select(int i) => setState(() {
        _tab = i;
        _visited.add(i);
      });

  void _tap(int i) {
    HapticFeedback.selectionClick();
    // 오늘을 다시 누르면 오늘로 돌아온다.
    if (i == 0 && _tab == 0) ref.read(dayPickerProvider).backToToday();
    _select(i);
  }

  void _compose() {
    // 모음·기록에서 적으면 보고 있던 날이 화면에 없다. 오늘에 넣는다.
    if (_tab > 1) ref.read(dayPickerProvider).backToToday();
    unawaited(openComposer(context));
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(notificationChannelsProvider)
      ..watch(deviceSyncProvider);
    ref.listen(todosRepositoryProvider, (_, repo) => _watchFailures(repo.failures));
    if (_failures == null) _watchFailures(ref.read(todosRepositoryProvider).failures);

    final b = context.brio;
    final l = context.l;
    final tabs = <(IconData, IconData, String)>[
      (Icons.today_outlined, Icons.today_rounded, l.today),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, l.tabPlan),
      (Icons.inbox_outlined, Icons.inbox_rounded, l.tabLibrary),
      (Icons.bar_chart_outlined, Icons.bar_chart_rounded, l.tabRecord),
    ];
    final body = IndexedStack(
      index: _tab,
      children: [
        for (final (i, screen) in const [
          DayScreen(),
          PlanScreen(),
          LibraryScreen(),
          RecordScreen(),
        ].indexed)
          _visited.contains(i)
              ? TickerMode(enabled: i == _tab, child: screen)
              : const SizedBox.shrink(),
      ],
    );
    final wide = MediaQuery.sizeOf(context).width >= 760;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(b),
      child: PopScope(
        // 다른 탭에서 뒤로 가면 오늘로, 오늘에서 뒤로 가면 앱을 나간다.
        canPop: _tab == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _select(0);
        },
        child: Scaffold(
          body: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Rail(tabs: tabs, index: _tab, onTap: _tap, onAdd: _compose),
                    VerticalDivider(width: 1, color: b.line),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar:
              wide ? null : _Bar(tabs: tabs, index: _tab, onTap: _tap, onAdd: _compose),
        ),
      ),
    );
  }

  StreamSubscription<Object>? _failures;

  /// 저장이 거절되면 알린다. 화면에는 이미 반영돼 있어 말하지 않으면 저장된 줄 안다.
  void _watchFailures(Stream<Object> failures) {
    final old = _failures;
    if (old != null) {
      _subs.remove(old);
      unawaited(old.cancel());
    }
    _subs.add(_failures = failures.listen((_) {
      if (mounted) notify(context, context.l.saveFailed);
    }));
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.tabs, required this.index, required this.onTap, required this.onAdd});
  final List<(IconData, IconData, String)> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: b.canvas,
        border: Border(top: BorderSide(color: b.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (final i in const [0, 1]) Expanded(child: _tab(i)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _AddButton(onAdd),
              ),
              for (final i in const [2, 3]) Expanded(child: _tab(i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(int i) => _TabItem(tab: tabs[i], selected: i == index, onTap: () => onTap(i));
}

class _Rail extends StatelessWidget {
  const _Rail({required this.tabs, required this.index, required this.onTap, required this.onAdd});
  final List<(IconData, IconData, String)> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => SafeArea(
        right: false,
        child: SizedBox(
          width: 88,
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                _AddButton(onAdd),
                const SizedBox(height: 16),
                for (final (i, t) in tabs.indexed)
                  SizedBox(
                    height: 68,
                    width: 88,
                    child: _TabItem(tab: t, selected: i == index, onTap: () => onTap(i)),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.selected, required this.onTap});
  final (IconData, IconData, String) tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final (icon, active, label) = tab;
    final color = selected ? b.ink : b.ink2;
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        radius: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? active : icon, size: 25, color: color),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                style: type(12, weight: selected ? 700 : 500, color: color, tracking: 0)),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton(this.onTap);
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return Tooltip(
      message: context.l.addTodo,
      child: Material(
        color: b.action,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 62,
            height: 48,
            child: Icon(Icons.add_rounded, size: 28, color: b.onAction),
          ),
        ),
      ),
    );
  }
}
