import 'dart:async' show Timer, unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/achievement.dart';
import '../models/todo.dart';
import '../providers/achievements_provider.dart';
import '../providers/app_settings_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/todos_provider.dart';
import '../screens/achievements_screen.dart';
import '../screens/all_view_screen.dart';
import '../screens/home_screen.dart';
import '../screens/lists_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/stats_screen.dart';
import '../services/home_widget_service.dart';
import '../services/notifications_service.dart';
import '../theme.dart';
import 'brio_components.dart';
import 'todo_editor_sheet.dart';

/// 4탭 셸 (오늘 / 전체 / 컬렉션 / 성장)과 `+` 버튼.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _index = 0;

  /// 처음 방문하는 탭만 지연 마운트해 초기 프레임 생성 비용 최소화.
  final Set<int> _mountedTabs = {0};
  Timer? _sideEffectTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(achievementsProvider.notifier).unlockStream.listen(_onUnlock);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sideEffectTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(currentDayProvider.notifier).refresh();
    }
  }

  void _onUnlock(AchievementDef def) {
    if (!mounted) return;
    final t = context.brio;
    final localeCode = ref.read(localeProvider)?.languageCode ?? 'ko';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: t.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(def.icon, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '업적 달성 · ${def.name.forLocale(localeCode)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: t.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    def.desc.forLocale(localeCode),
                    style: TextStyle(fontSize: 12, color: t.inkSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _scheduleSideEffects(List<Todo> todos) {
    _sideEffectTimer?.cancel();
    _sideEffectTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      unawaited(ref.read(achievementsProvider.notifier).checkAgainst(todos));
      unawaited(HomeWidgetService.instance.updateFromTodos(todos));
      unawaited(_syncOngoingNotification(todos));
    });
  }

  Future<void> _syncOngoingNotification(List<Todo> todos) async {
    final s = ref.read(appSettingsProvider);
    if (!s.statusBarOngoingEnabled) {
      await NotificationsService.instance.cancelOngoing();
      return;
    }
    final todayKey = dateKey(DateTime.now());
    final active = todos
        .where((t) => t.date == todayKey && !t.completed)
        .toList()
      ..sort(compareTodos);
    await NotificationsService.instance.showOngoing(
      activeCount: active.length,
      firstLine: active.isEmpty ? '' : active.first.text,
    );
  }

  void _goToTab(int i) {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _index = i;
      _mountedTabs.add(i);
    });
  }

  Future<void> _openQuickAdd() async {
    unawaited(HapticFeedback.lightImpact());
    await openTodoEditorSheet(context, ref: ref);
  }

  Widget _buildTab(int idx) {
    if (!_mountedTabs.contains(idx)) return const SizedBox.shrink();
    switch (idx) {
      case 0:
        return HomeScreen(onTagToHome: _goToTab);
      case 1:
        return const AllViewScreen();
      case 2:
        return ListsScreen(onSelectTagDate: (_) => _goToTab(0));
      case 3:
      default:
        return const GrowthScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;

    ref.listen(todosStreamProvider, (_, next) {
      final list = next.asData?.value;
      if (list != null) _scheduleSideEffects(list);
    });

    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 760 ||
        MediaQuery.of(context).orientation == Orientation.landscape;

    final bodyContent = IndexedStack(
      index: _index,
      children: [
        for (var i = 0; i < 4; i++) _buildTab(i),
      ],
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            _SideRail(
              selectedIndex: _index,
              onSelect: _goToTab,
              onQuickAdd: _openQuickAdd,
            ),
            VerticalDivider(width: 1, color: t.borderSubtle),
            Expanded(child: bodyContent),
          ],
        ),
      );
    }

    return Scaffold(
      body: bodyContent,
      bottomNavigationBar: _FloatingBottomDock(
        selectedIndex: _index,
        onSelect: _goToTab,
        onQuickAdd: _openQuickAdd,
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const List<_NavItem> _kNavItems = [
  _NavItem(
    icon: Icons.today_outlined,
    selectedIcon: Icons.today_rounded,
    label: '오늘',
  ),
  _NavItem(
    icon: Icons.format_list_bulleted_rounded,
    selectedIcon: Icons.format_list_bulleted_rounded,
    label: '전체',
  ),
  _NavItem(
    icon: Icons.label_outline_rounded,
    selectedIcon: Icons.label_rounded,
    label: '컬렉션',
  ),
  _NavItem(
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
    label: '성장',
  ),
];

class _FloatingBottomDock extends StatelessWidget {
  const _FloatingBottomDock({
    required this.selectedIndex,
    required this.onSelect,
    required this.onQuickAdd,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    // 화면 아래에 붙은 납작한 바. 위쪽 가는 선으로만 본문과 나눈다.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.canvas,
        border: Border(top: BorderSide(color: t.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              const SizedBox(width: 4),
              for (var i = 0; i < _kNavItems.length; i++)
                Expanded(
                  child: _DockButton(
                    item: _kNavItems[i],
                    selected: selectedIndex == i,
                    onTap: () => onSelect(i),
                  ),
                ),
              const SizedBox(width: 8),
              Material(
                color: t.brandFill,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onQuickAdd,
                  child: const SizedBox(
                    width: 48,
                    height: 44,
                    child: Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            selected ? item.selectedIcon : item.icon,
            size: 21,
            color: selected ? t.inkPrimary : t.inkMuted,
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              color: selected ? t.inkPrimary : t.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.selectedIndex,
    required this.onSelect,
    required this.onQuickAdd,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Container(
      width: 82,
      color: t.surface,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 14),
            Material(
              color: t.brandFill,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onQuickAdd,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.add_rounded, color: Colors.white, size: 25),
                ),
              ),
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < _kNavItems.length; i++)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: _DockButton(
                    item: _kNavItems[i],
                    selected: selectedIndex == i,
                    onTap: () => onSelect(i),
                  ),
                ),
              ),
            const Spacer(),
            IconButton(
              tooltip: '설정',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
              icon: Icon(Icons.tune_rounded, color: t.inkSecondary),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// 통계 + 업적을 하나의 탭에 합친 화면.
class GrowthScreen extends StatefulWidget {
  const GrowthScreen({super.key});

  @override
  State<GrowthScreen> createState() => _GrowthScreenState();
}

class _GrowthScreenState extends State<GrowthScreen> {
  String _mode = 'stats';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('성장'),
        actions: const [BrioSettingsButton(), SizedBox(width: 4)],
      ),
      body: BrioResponsiveCenter(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: BrioPillTabs<String>(
                value: _mode,
                onChanged: (v) => setState(() => _mode = v),
                items: const [
                  ('stats', '활동 통계'),
                  ('achievements', '업적 배지'),
                ],
              ),
            ),
            Expanded(
              child: _mode == 'stats'
                  ? const StatsScreen(embedded: true)
                  : const AchievementsScreen(embedded: true),
            ),
          ],
        ),
      ),
    );
  }
}
