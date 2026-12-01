import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../l10n/app_localizations.dart';
import '../models/todo.dart';
import '../providers/todos_provider.dart';
import '../services/todo_actions.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';
import '../widgets/todo_editor_sheet.dart';
import 'search_screen.dart';

enum _HomeFilter { all, active, priority }

/// 홈 화면 — Daily Command Center.
/// 컴팩트 커맨드 헤더 + 7일/월간 확장 캘린더 + 밀린 할 일 구출 카드 + 빠른 입력 + 스와이프 리스트.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.onTagToHome});

  final void Function(int tabIndex)? onTagToHome;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _calendarExpanded = false;
  bool _showCompleted = true;
  bool _showOverdueList = false;
  _HomeFilter _filter = _HomeFilter.all;
  String? _tagFilter;

  late final TodoActions _actions = TodoActions(ref);

  Future<void> _openEditor(Todo? initial, {List<String>? tags}) async {
    await openTodoEditorSheet(
      context,
      ref: ref,
      initial: initial,
      defaultDate: ref.read(selectedDateProvider),
      initialTags: tags,
    );
  }

  Future<void> _rescueOverdue(List<Todo> overdue) async {
    unawaited(HapticFeedback.mediumImpact());
    final count = overdue.length;
    await _actions.moveOverdueToToday(overdue);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('밀린 할 일 $count개를 오늘로 옮겼어요')),
    );
  }

  List<Todo> _applyFilter(List<Todo> list) {
    return list.where((t) {
      if (_tagFilter != null && !t.tags.contains(_tagFilter)) return false;
      switch (_filter) {
        case _HomeFilter.active:
          return !t.completed;
        case _HomeFilter.priority:
          return t.priority == 'urgent' || t.priority == 'high';
        case _HomeFilter.all:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = context.brio;
    final todosAsync = ref.watch(todosStreamProvider);
    final selected = ref.watch(selectedDateProvider);
    final dateTodos = ref.watch(selectedDateTodosProvider);
    final overdue = ref.watch(overdueTodosProvider);
    final streak =
        ref.watch(todoStatsSummaryProvider.select((s) => s.streak));
    final dateStats = ref.watch(dateStatsMapProvider);

    final today = ref.watch(currentDayProvider);
    final isToday = selected == today;

    final filtered = _applyFilter(dateTodos);
    final activeTodos = filtered.where((e) => !e.completed).toList();
    final doneTodos = filtered.where((e) => e.completed).toList();

    final dayTags = <String>{
      for (final item in dateTodos) ...item.tags,
    }.toList();

    final isTabletSplit = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(l.appTitle),
        actions: [
          if (!isToday)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton(
                onPressed: () {
                  unawaited(HapticFeedback.selectionClick());
                  ref.read(selectedDateProvider.notifier).resetToToday();
                },
                style: TextButton.styleFrom(
                  backgroundColor: t.brandSoft,
                  foregroundColor: t.brandOnSoft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Text(l.today, style: const TextStyle(fontSize: 12)),
              ),
            ),
          IconButton(
            tooltip: l.search,
            icon: Icon(Icons.search_rounded, color: t.inkSecondary),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
            ),
          ),
          const BrioSettingsButton(),
          const SizedBox(width: 6),
        ],
      ),
      body: todosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l.errorPrefix(e.toString()))),
        data: (_) {
          if (isTabletSplit) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 390,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 12, 32),
                        child: Column(
                          children: [
                            _DailyCommandHeader(
                              selectedDate: selected,
                              totalCount: dateTodos.length,
                              completedCount:
                                  dateTodos.where((e) => e.completed).length,
                              streak: streak,
                            ),
                            const SizedBox(height: 14),
                            _CalendarPanel(
                              selectedDate: selected,
                              expanded: _calendarExpanded,
                              dateStats: dateStats,
                              onToggleExpanded: () => setState(
                                () => _calendarExpanded = !_calendarExpanded,
                              ),
                              onSelect: (key) => ref
                                  .read(selectedDateProvider.notifier)
                                  .set(key),
                            ),
                            if (isToday && overdue.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _OverdueRescueCard(
                                overdue: overdue,
                                expanded: _showOverdueList,
                                onToggleExpand: () => setState(
                                  () => _showOverdueList = !_showOverdueList,
                                ),
                                onMoveAllToday: () => _rescueOverdue(overdue),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    VerticalDivider(width: 1, color: t.borderSubtle),
                    Expanded(
                      child: _buildTaskScroll(
                        t: t,
                        l: l,
                        isToday: isToday,
                        dateTodos: dateTodos,
                        activeTodos: activeTodos,
                        doneTodos: doneTodos,
                        dayTags: dayTags,
                        includeHeaderAndCalendar: false,
                        overdue: overdue,
                        selected: selected,
                        streak: streak,
                        dateStats: dateStats,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return BrioResponsiveCenter(
            child: _buildTaskScroll(
              t: t,
              l: l,
              isToday: isToday,
              dateTodos: dateTodos,
              activeTodos: activeTodos,
              doneTodos: doneTodos,
              dayTags: dayTags,
              includeHeaderAndCalendar: true,
              overdue: overdue,
              selected: selected,
              streak: streak,
              dateStats: dateStats,
            ),
          );
        },
      ),
    );
  }

  Widget _buildTaskScroll({
    required BrioThemeTokens t,
    required AppLocalizations l,
    required bool isToday,
    required List<Todo> dateTodos,
    required List<Todo> activeTodos,
    required List<Todo> doneTodos,
    required List<String> dayTags,
    required bool includeHeaderAndCalendar,
    required List<Todo> overdue,
    required String selected,
    required int streak,
    required Map<String, ({int total, int done, bool hasUrgent})> dateStats,
  }) {
    final completedCount = dateTodos.where((e) => e.completed).length;

    return CustomScrollView(
      slivers: [
        if (includeHeaderAndCalendar) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: _DailyCommandHeader(
                selectedDate: selected,
                totalCount: dateTodos.length,
                completedCount: completedCount,
                streak: streak,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _CalendarPanel(
                selectedDate: selected,
                expanded: _calendarExpanded,
                dateStats: dateStats,
                onToggleExpanded: () =>
                    setState(() => _calendarExpanded = !_calendarExpanded),
                onSelect: (key) =>
                    ref.read(selectedDateProvider.notifier).set(key),
              ),
            ),
          ),
          if (isToday && overdue.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _OverdueRescueCard(
                  overdue: overdue,
                  expanded: _showOverdueList,
                  onToggleExpand: () =>
                      setState(() => _showOverdueList = !_showOverdueList),
                  onMoveAllToday: () => _rescueOverdue(overdue),
                ),
              ),
            ),
        ],

        // 빠른 입력 트리거 바
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: _QuickCaptureBar(
              onTap: () => _openEditor(
                null,
                tags: _tagFilter != null ? [_tagFilter!] : null,
              ),
            ),
          ),
        ),

        // 3개 이상일 때 빠른 필터 칩
        if (dateTodos.length >= 3)
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  _FilterChipPill(
                    label: '전체 ${dateTodos.length}',
                    selected:
                        _filter == _HomeFilter.all && _tagFilter == null,
                    onTap: () => setState(() {
                      _filter = _HomeFilter.all;
                      _tagFilter = null;
                    }),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipPill(
                    label: '진행 중 ${dateTodos.length - completedCount}',
                    selected: _filter == _HomeFilter.active,
                    onTap: () => setState(() => _filter =
                        _filter == _HomeFilter.active
                            ? _HomeFilter.all
                            : _HomeFilter.active),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipPill(
                    label: '중요',
                    selected: _filter == _HomeFilter.priority,
                    onTap: () => setState(() => _filter =
                        _filter == _HomeFilter.priority
                            ? _HomeFilter.all
                            : _HomeFilter.priority),
                  ),
                  for (final tag in dayTags) ...[
                    const SizedBox(width: 6),
                    _FilterChipPill(
                      label: '#$tag',
                      selected: _tagFilter == tag,
                      onTap: () => setState(() =>
                          _tagFilter = _tagFilter == tag ? null : tag),
                    ),
                  ],
                ],
              ),
            ),
          ),

        if (dateTodos.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: BrioEmptyState(
              iconData: isToday
                  ? Icons.wb_sunny_outlined
                  : Icons.event_available_rounded,
              title: isToday ? '오늘 일정이 비어 있어요' : l.noTodosOnDate,
              subtitle: "'내일 오후 3시 치과 !!'처럼 입력하면 날짜와 우선순위를 알아서 채워드려요.",
              actionLabel: '첫 할 일 추가',
              onAction: () => _openEditor(null),
            ),
          )
        else ...[
          if (activeTodos.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              sliver: SliverList.separated(
                itemCount: activeTodos.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => BrioSwipeableTodoTile(
                  todo: activeTodos[i],
                  onTagTap: (tag) => setState(() =>
                      _tagFilter = _tagFilter == tag ? null : tag),
                ),
              ),
            ),
          if (doneTodos.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 16, 6),
                child: InkWell(
                  onTap: () =>
                      setState(() => _showCompleted = !_showCompleted),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          _showCompleted
                              ? Icons.expand_more_rounded
                              : Icons.chevron_right_rounded,
                          size: 18,
                          color: t.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '완료됨',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: t.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: t.successSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${doneTodos.length}',
                            style: BrioNumStyle.of(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: t.successOnSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_showCompleted)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                sliver: SliverList.separated(
                  itemCount: doneTodos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => BrioSwipeableTodoTile(
                    todo: doneTodos[i],
                    onTagTap: (tag) => setState(() =>
                        _tagFilter = _tagFilter == tag ? null : tag),
                  ),
                ),
              ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ],
    );
  }
}

class _DailyCommandHeader extends StatelessWidget {
  const _DailyCommandHeader({
    required this.selectedDate,
    required this.totalCount,
    required this.completedCount,
    required this.streak,
  });

  final String selectedDate;
  final int totalCount;
  final int completedCount;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final now = DateTime.now();
    final todayDay = DateTime(now.year, now.month, now.day);
    final d = parseDateKey(selectedDate);
    final targetDay = DateTime(d.year, d.month, d.day);
    final diff = targetDay.difference(todayDay).inDays;
    const wd = ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일'];

    final String relLabel;
    if (diff == 0) {
      relLabel = '오늘';
    } else if (diff == 1) {
      relLabel = '내일';
    } else if (diff == -1) {
      relLabel = '어제';
    } else if (diff > 1) {
      relLabel = 'D-$diff';
    } else {
      relLabel = '${diff.abs()}일 전';
    }

    final remaining = totalCount - completedCount;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;

    final String subtitle;
    if (totalCount == 0) {
      subtitle = '여유로운 하루 · 가볍게 일정을 잡아보세요';
    } else if (remaining == 0) {
      subtitle = '모든 계획을 완벽하게 마쳤어요!';
    } else {
      subtitle = '남은 할 일 $remaining개 · 한 걸음씩 해내요';
    }

    return BrioCard(
      elevation: 1,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: diff == 0 ? t.brandSoft : t.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        relLabel,
                        style: BrioNumStyle.of(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: diff == 0 ? t.brandOnSoft : t.inkSecondary,
                        ),
                      ),
                    ),
                    if (streak > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: t.surfaceSubtle,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.local_fire_department_rounded,
                                size: 12, color: t.warning),
                            const SizedBox(width: 3),
                            Text(
                              '$streak일',
                              style: BrioNumStyle.of(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: t.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${d.month}월 ${d.day}일',
                        style: BrioNumStyle.of(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: t.inkPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        wd[(d.weekday - 1) % 7],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: remaining == 0 && totalCount > 0
                        ? t.success
                        : t.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          BrioProgressRing(
            progress: progress,
            size: 56,
            strokeWidth: 5.0,
            center: totalCount == 0
                ? Text(
                    '0/0',
                    style: BrioNumStyle.of(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.inkMuted,
                    ),
                  )
                : remaining == 0
                    ? Icon(Icons.check_rounded, size: 22, color: t.success)
                    : Text(
                        '$completedCount/$totalCount',
                        style: BrioNumStyle.of(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: t.inkPrimary,
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _CalendarPanel extends StatelessWidget {
  const _CalendarPanel({
    required this.selectedDate,
    required this.expanded,
    required this.dateStats,
    required this.onToggleExpanded,
    required this.onSelect,
  });

  final String selectedDate;
  final bool expanded;
  final Map<String, ({int total, int done, bool hasUrgent})> dateStats;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final focused = parseDateKey(selectedDate);
    final weekStart = focused.subtract(Duration(days: focused.weekday - 1));
    final todayKey = dateKey(DateTime.now());
    const dayLabels = ['월', '화', '수', '목', '금', '토', '일'];

    return BrioCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(Icons.chevron_left_rounded,
                    size: 20, color: t.inkSecondary),
                onPressed: () {
                  final delta = expanded ? -28 : -7;
                  onSelect(dateKey(focused.add(Duration(days: delta))));
                },
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${focused.year}년 ${focused.month}월',
                    style: BrioNumStyle.of(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: t.inkPrimary,
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(Icons.chevron_right_rounded,
                    size: 20, color: t.inkSecondary),
                onPressed: () {
                  final delta = expanded ? 28 : 7;
                  onSelect(dateKey(focused.add(Duration(days: delta))));
                },
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  unawaited(HapticFeedback.selectionClick());
                  onToggleExpanded();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: expanded ? t.brandSoft : t.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        expanded ? '주간' : '월간',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: expanded ? t.brandOnSoft : t.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: expanded ? t.brandOnSoft : t.inkSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: GestureDetector(
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v < -250) {
                  onSelect(dateKey(focused.add(const Duration(days: 7))));
                } else if (v > 250) {
                  onSelect(dateKey(focused.subtract(const Duration(days: 7))));
                }
              },
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: () {
                        final d = weekStart.add(Duration(days: i));
                        final key = dateKey(d);
                        final isSelected = key == selectedDate;
                        final isToday = key == todayKey;
                        final stat = dateStats[key];
                        final hasTodos = (stat?.total ?? 0) > 0;
                        final allDone =
                            hasTodos && stat!.done == stat.total;
                        final hasUrgent = stat?.hasUrgent ?? false;

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            unawaited(HapticFeedback.selectionClick());
                            onSelect(key);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? t.brandFill
                                  : isToday
                                      ? t.surfaceSubtle
                                      : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  dayLabels[i],
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.85)
                                        : (i >= 5 ? t.inkMuted : t.inkSecondary),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${d.day}',
                                  style: BrioNumStyle.of(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? Colors.white
                                        : isToday
                                            ? t.brandOnSoft
                                            : t.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: !hasTodos
                                        ? Colors.transparent
                                        : isSelected
                                            ? Colors.white
                                            : hasUrgent
                                                ? t.urgent
                                                : allDone
                                                    ? t.success
                                                    : t.brand,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }(),
                    ),
                ],
              ),
            ),
            secondChild: TableCalendar<void>(
              firstDay: DateTime(2020, 1, 1),
              lastDay: DateTime(2100, 12, 31),
              focusedDay: focused,
              headerVisible: false,
              startingDayOfWeek: StartingDayOfWeek.monday,
              rowHeight: 40,
              daysOfWeekHeight: 24,
              selectedDayPredicate: (d) => dateKey(d) == selectedDate,
              onDaySelected: (sel, _) {
                unawaited(HapticFeedback.selectionClick());
                onSelect(dateKey(sel));
              },
              onPageChanged: (day) => onSelect(dateKey(day)),
              daysOfWeekStyle: DaysOfWeekStyle(
                dowTextFormatter: (d, _) => dayLabels[(d.weekday - 1) % 7],
                weekdayStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: t.inkSecondary,
                ),
                weekendStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: t.inkMuted,
                ),
              ),
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                defaultTextStyle: BrioNumStyle.of(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: t.inkPrimary,
                ),
                weekendTextStyle: BrioNumStyle.of(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: t.inkSecondary,
                ),
                selectedDecoration: BoxDecoration(
                  color: t.brandFill,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: t.surfaceSubtle,
                  shape: BoxShape.circle,
                ),
                todayTextStyle: BrioNumStyle.of(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: t.brandOnSoft,
                ),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (_, day, _) {
                  final stat = dateStats[dateKey(day)];
                  if (stat == null || stat.total == 0) return null;
                  final color = stat.hasUrgent
                      ? t.urgent
                      : (stat.done == stat.total ? t.success : t.brand);
                  return Positioned(
                    bottom: 4,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverdueRescueCard extends StatelessWidget {
  const _OverdueRescueCard({
    required this.overdue,
    required this.expanded,
    required this.onToggleExpand,
    required this.onMoveAllToday,
  });

  final List<Todo> overdue;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onMoveAllToday;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return BrioCard(
      backgroundColor: t.surface,
      borderColor: t.borderSubtle,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: t.urgentSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.history_toggle_off_rounded,
                    size: 16, color: t.urgent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: onToggleExpand,
                  child: Text(
                    '밀린 할 일 ${overdue.length}개',
                    style: BrioNumStyle.of(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: t.inkPrimary,
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: onMoveAllToday,
                style: TextButton.styleFrom(
                  backgroundColor: t.urgentSoft,
                  foregroundColor: t.urgentOnSoft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  '오늘로 옮기기',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onToggleExpand,
                child: Icon(
                  expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 20,
                  color: t.inkSecondary,
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      children: [
                        for (final item in overdue.take(4))
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: t.urgent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: t.inkSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.date.substring(5),
                                  style: BrioNumStyle.of(
                                    fontSize: 11,
                                    color: t.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (overdue.length > 4)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '외 ${overdue.length - 4}개 더 있음',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: t.inkMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _QuickCaptureBar extends StatelessWidget {
  const _QuickCaptureBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return BrioCard(
      onTap: onTap,
      backgroundColor: t.surface,
      borderColor: t.borderSubtle,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: t.surfaceSubtle,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.add_rounded, size: 15, color: t.inkSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "할 일 빠르게 추가 · '내일 오후 3시 치과 !!'",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: t.inkMuted,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return GestureDetector(
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? t.brandSoft : t.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? t.brand.withValues(alpha: 0.4) : t.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: BrioNumStyle.of(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? t.brandOnSoft : t.inkSecondary,
          ),
        ),
      ),
    );
  }
}
