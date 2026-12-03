import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/todo.dart';
import '../providers/todos_provider.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';
import '../widgets/todo_editor_sheet.dart';
import 'search_screen.dart';

enum _Range { all, week, month }

enum _StatusFilter { all, active, important, done }

/// 전체 타임라인 뷰 — 기간 & 상태 필터 + 가벼운 보더형 타임라인 그룹.
class AllViewScreen extends ConsumerStatefulWidget {
  const AllViewScreen({super.key});

  @override
  ConsumerState<AllViewScreen> createState() => _AllViewScreenState();
}

class _AllViewScreenState extends ConsumerState<AllViewScreen> {
  _Range _range = _Range.all;
  _StatusFilter _status = _StatusFilter.all;

  bool _matchesRange(Todo t, DateTime now, DateTime weekStart, DateTime weekEnd) {
    if (_range == _Range.all) return true;
    final d = parseDateKey(t.date);
    if (_range == _Range.month) {
      return d.year == now.year && d.month == now.month;
    }
    return !d.isBefore(weekStart) && d.isBefore(weekEnd);
  }

  bool _matchesStatus(Todo t) {
    switch (_status) {
      case _StatusFilter.active:
        return !t.completed;
      case _StatusFilter.important:
        return !t.completed && (t.priority == 'urgent' || t.priority == 'high');
      case _StatusFilter.done:
        return t.completed;
      case _StatusFilter.all:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = context.brio;
    final todosAsync = ref.watch(todosStreamProvider);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 7));
    final todayStr = dateKey(today);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(l.allView),
        actions: [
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
      body: BrioResponsiveCenter(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: BrioPillTabs<_Range>(
                value: _range,
                onChanged: (v) => setState(() => _range = v),
                items: [
                  (_Range.all, l.filterAll),
                  (_Range.week, l.filterWeek),
                  (_Range.month, l.filterMonth),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Row(
                children: [
                  for (final entry in const [
                    (_StatusFilter.all, '모두'),
                    (_StatusFilter.active, '진행 중'),
                    (_StatusFilter.important, '긴급 · 높음'),
                    (_StatusFilter.done, '완료됨'),
                  ]) ...[
                    GestureDetector(
                      onTap: () {
                        unawaited(HapticFeedback.selectionClick());
                        setState(() => _status = entry.$1);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _status == entry.$1 ? t.brandSoft : t.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _status == entry.$1
                                ? t.brand.withValues(alpha: 0.4)
                                : t.borderSubtle,
                          ),
                        ),
                        child: Text(
                          entry.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _status == entry.$1
                                ? t.brandOnSoft
                                : t.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            Expanded(
              child: todosAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    Center(child: Text(l.errorPrefix(e.toString()))),
                data: (todos) {
                  final filtered = todos
                      .where((item) =>
                          _matchesRange(item, now, weekStart, weekEnd) &&
                          _matchesStatus(item))
                      .toList()
                    ..sort((a, b) {
                      final c = a.date.compareTo(b.date);
                      return c != 0 ? c : compareTodos(a, b);
                    });

                  if (filtered.isEmpty) {
                    return BrioEmptyState(
                      iconData: Icons.view_timeline_outlined,
                      title: '표시할 일정이 없어요',
                      subtitle: '필터를 바꾸거나 새 일정을 추가해 타임라인을 채워보세요.',
                      actionLabel: '할 일 추가',
                      onAction: () => openTodoEditorSheet(context, ref: ref),
                    );
                  }

                  final grouped = <String, List<Todo>>{};
                  for (final item in filtered) {
                    grouped.putIfAbsent(item.date, () => []).add(item);
                  }
                  final entries = grouped.entries.toList();

                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                        sliver: SliverList.builder(
                          itemCount: entries.length,
                          itemBuilder: (_, i) {
                            final e = entries[i];
                            return _DateTimelineGroup(
                              date: e.key,
                              todos: e.value,
                              todayStr: todayStr,
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateTimelineGroup extends StatelessWidget {
  const _DateTimelineGroup({
    required this.date,
    required this.todos,
    required this.todayStr,
  });

  final String date;
  final List<Todo> todos;
  final String todayStr;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final isToday = date == todayStr;
    final doneCount = todos.where((e) => e.completed).length;
    final isOverdueGroup =
        date.compareTo(todayStr) < 0 && doneCount < todos.length;

    final dotColor = isToday
        ? t.brand
        : isOverdueGroup
            ? t.urgent
            : t.borderStrong;

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  formatRelativeDateLabel(date),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isToday
                        ? t.brand
                        : isOverdueGroup
                            ? t.urgent
                            : t.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: doneCount == todos.length
                      ? t.successSoft
                      : t.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$doneCount/${todos.length}',
                  style: BrioNumStyle.of(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: doneCount == todos.length
                        ? t.successOnSoft
                        : t.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.only(left: 14),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: isToday
                      ? t.brand.withValues(alpha: 0.35)
                      : t.borderSubtle,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              children: [
                for (var i = 0; i < todos.length; i++) ...[
                  BrioSwipeableTodoTile(todo: todos[i]),
                  if (i != todos.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
