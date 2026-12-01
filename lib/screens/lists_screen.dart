import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/todo.dart';
import '../providers/todos_provider.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';
import '../widgets/todo_editor_sheet.dart';
import 'search_screen.dart';

enum _SmartCollectionKind { urgent, recurring, upcoming, completed }

/// 컬렉션 & 태그 허브 — 스마트 컬렉션 2x2 + 인터랙티브 태그 카드.
class ListsScreen extends ConsumerWidget {
  const ListsScreen({super.key, this.onSelectTagDate});

  final void Function(String date)? onSelectTagDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final t = context.brio;
    final summary = ref.watch(todoStatsSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('컬렉션'),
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
        child: CustomScrollView(
          slivers: [
            // 스마트 컬렉션 2x2 그리드
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '스마트 컬렉션',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: t.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount:
                          MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.55,
                      children: [
                        _SmartCollectionCard(
                          icon: Icons.priority_high_rounded,
                          title: '긴급 · 높음',
                          count: summary.urgentIncompleteCount,
                          iconColor: t.urgent,
                          softBg: t.surfaceSubtle,
                          onTap: () => _openSmartCollection(
                            context,
                            _SmartCollectionKind.urgent,
                          ),
                        ),
                        _SmartCollectionCard(
                          icon: Icons.autorenew_rounded,
                          title: '반복 루틴',
                          count: summary.recurringActiveCount,
                          iconColor: t.brand,
                          softBg: t.surfaceSubtle,
                          onTap: () => _openSmartCollection(
                            context,
                            _SmartCollectionKind.recurring,
                          ),
                        ),
                        _SmartCollectionCard(
                          icon: Icons.upcoming_rounded,
                          title: '예정된 일정',
                          count: summary.upcomingIncompleteCount,
                          iconColor: t.warning,
                          softBg: t.surfaceSubtle,
                          onTap: () => _openSmartCollection(
                            context,
                            _SmartCollectionKind.upcoming,
                          ),
                        ),
                        _SmartCollectionCard(
                          icon: Icons.task_alt_rounded,
                          title: '완료 기록',
                          count: summary.totalDone,
                          iconColor: t.success,
                          softBg: t.surfaceSubtle,
                          onTap: () => _openSmartCollection(
                            context,
                            _SmartCollectionKind.completed,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // 내 태그 섹션 헤더
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
                child: Row(
                  children: [
                    Text(
                      '내 태그',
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
                        color: t.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${summary.tagStats.length}',
                        style: BrioNumStyle.of(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: t.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (summary.tagStats.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: BrioEmptyState(
                  iconData: Icons.tag_rounded,
                  title: '등록된 태그가 아직 없어요',
                  subtitle: "할 일에 '#업무'처럼 해시태그를 붙이거나 태그 칩을 선택해 분류해보세요.",
                  actionLabel: '태그 포함 할 일 추가',
                  onAction: () => openTodoEditorSheet(
                    context,
                    ref: ref,
                    initialTags: const ['업무'],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                sliver: SliverList.separated(
                  itemCount: summary.tagStats.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final stat = summary.tagStats[i];
                    return _TagSummaryCard(
                      stat: stat,
                      onTap: () => _openTagDetail(context, stat.tag),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openSmartCollection(BuildContext context, _SmartCollectionKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CollectionDetailScreen(kind: kind),
      ),
    );
  }

  void _openTagDetail(BuildContext context, String tag) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CollectionDetailScreen(tag: tag),
      ),
    );
  }
}

class _SmartCollectionCard extends StatelessWidget {
  const _SmartCollectionCard({
    required this.icon,
    required this.title,
    required this.count,
    required this.iconColor,
    required this.softBg,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final int count;
  final Color iconColor;
  final Color softBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return BrioCard(
      elevation: 1,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              Text(
                '$count',
                style: BrioNumStyle.of(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: t.inkPrimary,
                ),
              ),
            ],
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: t.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TagSummaryCard extends StatelessWidget {
  const _TagSummaryCard({
    required this.stat,
    required this.onTap,
  });

  final TagStat stat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final (bg, fg) = BrioTagChip.paletteFor(stat.tag, t);
    final activeCount = stat.total - stat.done;
    final preview = stat.todos.take(3).toList();

    return BrioCard(
      elevation: 1,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  '#',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: fg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat.tag,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: t.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '남은 $activeCount개 · 완료 ${stat.done}개',
                      style: BrioNumStyle.of(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: t.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              BrioProgressRing(
                progress: stat.progress,
                size: 38,
                strokeWidth: 4,
                center: Text(
                  '${(stat.progress * 100).round()}',
                  style: BrioNumStyle.of(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: t.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: t.inkMuted, size: 20),
            ],
          ),
          if (preview.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in preview)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: t.surfaceSubtle.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        item.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: item.completed ? t.inkMuted : t.inkPrimary,
                          decoration: item.completed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 스마트 컬렉션 또는 태그 상세 화면 — 직접 추가/완료/스와이프 가능.
class _CollectionDetailScreen extends ConsumerWidget {
  const _CollectionDetailScreen({this.kind, this.tag});

  final _SmartCollectionKind? kind;
  final String? tag;

  String get _title {
    if (tag != null) return '#$tag';
    switch (kind!) {
      case _SmartCollectionKind.urgent:
        return '긴급 · 높음';
      case _SmartCollectionKind.recurring:
        return '반복 루틴';
      case _SmartCollectionKind.upcoming:
        return '예정된 일정';
      case _SmartCollectionKind.completed:
        return '완료 기록';
    }
  }

  List<Todo> _filter(List<Todo> todos) {
    final today = dateKey(DateTime.now());
    final list = todos.where((item) {
      if (tag != null) return item.tags.contains(tag);
      switch (kind!) {
        case _SmartCollectionKind.urgent:
          return !item.completed &&
              (item.priority == 'urgent' || item.priority == 'high');
        case _SmartCollectionKind.recurring:
          return !item.completed && item.recurrence != 'none';
        case _SmartCollectionKind.upcoming:
          return !item.completed && item.date.compareTo(today) >= 0;
        case _SmartCollectionKind.completed:
          return item.completed;
      }
    }).toList();
    list.sort((a, b) {
      final dc = a.date.compareTo(b.date);
      return dc != 0 ? dc : compareTodos(a, b);
    });
    return list;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(todosListProvider);
    final items = _filter(all);
    final canAdd = tag != null ||
        kind == _SmartCollectionKind.urgent ||
        kind == _SmartCollectionKind.upcoming;

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => openTodoEditorSheet(
                context,
                ref: ref,
                initialTags: tag != null ? [tag!] : null,
                initialPriority:
                    kind == _SmartCollectionKind.urgent ? 'high' : null,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('추가'),
            )
          : null,
      body: BrioResponsiveCenter(
        child: items.isEmpty
            ? BrioEmptyState(
                iconData: Icons.inbox_outlined,
                title: '해당하는 할 일이 없어요',
                subtitle: '이 컬렉션에 어울리는 할 일을 추가해보세요.',
                actionLabel: canAdd ? '할 일 추가' : null,
                onAction: canAdd
                    ? () => openTodoEditorSheet(
                          context,
                          ref: ref,
                          initialTags: tag != null ? [tag!] : null,
                          initialPriority: kind == _SmartCollectionKind.urgent
                              ? 'high'
                              : null,
                        )
                    : null,
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => BrioSwipeableTodoTile(
                  todo: items[i],
                  showDateBadge: true,
                ),
              ),
      ),
    );
  }
}
