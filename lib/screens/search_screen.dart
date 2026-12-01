import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/todo.dart';
import '../providers/achievements_provider.dart';
import '../providers/todos_provider.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';
import '../widgets/todo_editor_sheet.dart';

/// 즉시 스마트 검색 화면 — 빠른 필터 칩 + 태그 원탭 검색 + 결과 없을 시 1탭 추가.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();
  String _query = '';
  bool _onlyActive = false;
  bool _onlyImportant = false;
  String? _tagFilter;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool _match(Todo t, String q) {
    if (_onlyActive && t.completed) return false;
    if (_onlyImportant &&
        t.priority != 'urgent' &&
        t.priority != 'high') {
      return false;
    }
    if (_tagFilter != null && !t.tags.contains(_tagFilter)) return false;

    if (q.isEmpty) return true;
    final ql = q.toLowerCase();
    if (t.text.toLowerCase().contains(ql)) return true;
    if (t.description.toLowerCase().contains(ql)) return true;
    if (t.tags.any((tag) => tag.toLowerCase().contains(ql))) return true;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = context.brio;
    final todosAsync = ref.watch(todosStreamProvider);
    final topTags = ref.watch(todoStatsSummaryProvider.select((s) => s.allTags));

    final hasFilter =
        _query.isNotEmpty || _onlyActive || _onlyImportant || _tagFilter != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Container(
          height: 42,
          margin: const EdgeInsets.only(right: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: t.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 18, color: t.inkMuted),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: l.searchHint,
                    hintStyle: TextStyle(
                      color: t.inkMuted,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: t.inkPrimary,
                  ),
                  onChanged: (v) {
                    setState(() => _query = v.trim());
                    if (_query.isNotEmpty) {
                      ref
                          .read(achievementsProvider.notifier)
                          .setFlag('searchUsed');
                    }
                  },
                ),
              ),
              if (_query.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _ctrl.clear();
                    setState(() => _query = '');
                  },
                  child: Icon(Icons.close_rounded, size: 18, color: t.inkMuted),
                ),
            ],
          ),
        ),
      ),
      body: BrioResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(
                children: [
                  _SearchChip(
                    label: '진행 중만',
                    selected: _onlyActive,
                    onTap: () => setState(() => _onlyActive = !_onlyActive),
                  ),
                  const SizedBox(width: 6),
                  _SearchChip(
                    label: '긴급 · 높음',
                    selected: _onlyImportant,
                    onTap: () =>
                        setState(() => _onlyImportant = !_onlyImportant),
                  ),
                  for (final tag in topTags.take(6)) ...[
                    const SizedBox(width: 6),
                    _SearchChip(
                      label: '#$tag',
                      selected: _tagFilter == tag,
                      onTap: () => setState(
                        () => _tagFilter = _tagFilter == tag ? null : tag,
                      ),
                    ),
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
                  if (!hasFilter) {
                    return const BrioEmptyState(
                      iconData: Icons.manage_search_rounded,
                      title: '무엇을 찾고 계신가요?',
                      subtitle: '제목, 메모, 태그로 즉시 찾거나 위 필터 칩을 눌러보세요.',
                    );
                  }

                  final results = todos
                      .where((item) => _match(item, _query))
                      .toList()
                    ..sort((a, b) => b.date.compareTo(a.date));

                  if (results.isEmpty) {
                    return BrioEmptyState(
                      iconData: Icons.search_off_rounded,
                      title: _query.isNotEmpty
                          ? "'$_query' 검색 결과가 없어요"
                          : '조건에 맞는 할 일이 없어요',
                      subtitle: '새로운 할 일로 바로 등록할 수 있어요.',
                      actionLabel: _query.isNotEmpty
                          ? "'$_query' 할 일로 추가"
                          : '새 할 일 추가',
                      onAction: () async {
                        if (_query.isNotEmpty) {
                          await ref.read(todosRepositoryProvider).add(
                                text: _query,
                                date: ref.read(selectedDateProvider),
                                tags: _tagFilter != null
                                    ? [_tagFilter!]
                                    : const [],
                                priority:
                                    _onlyImportant ? 'high' : 'medium',
                              );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("'$_query' 추가했어요")),
                            );
                          }
                        } else {
                          await openTodoEditorSheet(context, ref: ref);
                        }
                      },
                    );
                  }

                  return CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                          child: Text(
                            '검색 결과 ${results.length}건',
                            style: BrioNumStyle.of(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: t.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        sliver: SliverList.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) => BrioSwipeableTodoTile(
                            todo: results[i],
                            showDateBadge: true,
                            onTagTap: (tag) => setState(() =>
                                _tagFilter = _tagFilter == tag ? null : tag),
                          ),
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

class _SearchChip extends StatelessWidget {
  const _SearchChip({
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
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? t.brandOnSoft : t.inkSecondary,
          ),
        ),
      ),
    );
  }
}
