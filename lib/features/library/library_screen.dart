import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../domain/todo.dart';
import '../../providers/achievements_provider.dart';
import '../../providers/todos_provider.dart';
import '../day/todo_row.dart';

enum LibraryFilter { open, done, repeating, all }

/// 조건에 맞는 할 일. 남은 일은 가까운 날부터, 끝낸 일은 최근 것부터.
List<Todo> filterTodos(
  List<Todo> todos, {
  LibraryFilter filter = LibraryFilter.all,
  String? tag,
  String query = '',
}) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  bool matches(Todo t) {
    final hay = [t.text, t.description, ...t.tags.map((x) => '#$x'), ...t.subtasks.map((s) => s.text)]
        .join('\n')
        .toLowerCase();
    return words.every(hay.contains);
  }

  final result = [
    for (final t in todos)
      if (switch (filter) {
            LibraryFilter.open => !t.completed,
            LibraryFilter.done => t.completed,
            LibraryFilter.repeating => t.isRecurring && !t.completed,
            LibraryFilter.all => true,
          } &&
          (tag == null || t.tags.contains(tag)) &&
          matches(t))
        t,
  ];
  final newestFirst = filter == LibraryFilter.done || filter == LibraryFilter.all;
  return result
    ..sort((a, b) {
      final byDay = newestFirst ? b.date.compareTo(a.date) : a.date.compareTo(b.date);
      return byDay != 0 ? byDay : compareTodos(a, b);
    });
}

/// 모음. 날짜에 매이지 않고 찾는다.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _query = TextEditingController();
  LibraryFilter _filter = LibraryFilter.open;
  String? _tag;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _flag(String name) =>
      unawaited(ref.read(achievementsProvider.notifier).setFlag(name));

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final l = context.l;
    final today = ref.watch(todayProvider);
    final tags = ref.watch(tagsProvider);
    // 보고 있던 태그의 마지막 일이 지워지면 태그 조건도 함께 풀린다.
    final tag = tags.any((t) => t.tag == _tag) ? _tag : null;
    final searching = _query.text.trim().isNotEmpty;
    // 찾는 중에는 끝낸 일까지 모두 본다.
    final found = filterTodos(
      ref.watch(todosListProvider),
      filter: searching ? LibraryFilter.all : _filter,
      tag: tag,
      query: _query.text,
    );

    final rows = <Object>[];
    String? day;
    for (final t in found) {
      if (t.date != day) rows.add(day = t.date);
      rows.add(t);
    }

    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: FieldHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(l.tabLibrary,
                              style: type(34, weight: 800, color: b.onField)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(l.todosCount(found.length),
                            style: type(15, weight: 700, color: b.onField)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty) _flag('searchUsed');
                    },
                    style: type(16, weight: 500, color: b.ink),
                    decoration: InputDecoration(
                      hintText: l.searchHint,
                      fillColor: b.canvas,
                      prefixIcon: Icon(Icons.search_rounded, color: b.ink2),
                      suffixIcon: _query.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l.clear,
                              onPressed: () => setState(_query.clear),
                              icon: Icon(Icons.close_rounded, color: b.ink2),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Centered(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 14),
                  if (!searching)
                    _strip([
                      for (final (f, label) in [
                        (LibraryFilter.open, l.filterOpen),
                        (LibraryFilter.done, l.filterDone),
                        (LibraryFilter.repeating, l.fieldRecurrence),
                        (LibraryFilter.all, l.filterAll),
                      ])
                        Pill(
                          label: label,
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        ),
                    ]),
                  if (tags.isNotEmpty) ...[
                    if (!searching) const SizedBox(height: 8),
                    _strip([
                      for (final t in tags)
                        Pill(
                          label: t.open == 0 ? '#${t.tag}' : '#${t.tag}  ${t.open}',
                          selected: tag == t.tag,
                          onTap: () {
                            _flag('collectionVisited');
                            setState(() => _tag = tag == t.tag ? null : t.tag);
                          },
                        ),
                    ]),
                  ],
                ],
              ),
            ),
          ),
          if (found.isEmpty)
            SliverToBoxAdapter(
              child: Centered(
                child: EmptyNote(
                  title: searching
                      ? l.searchEmpty(_query.text.trim())
                      : switch (_filter) {
                          LibraryFilter.done => l.noDone,
                          LibraryFilter.repeating => l.noRepeating,
                          _ => l.noTodos,
                        },
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) => Centered(
                child: switch (rows[i]) {
                  final Todo t => TodoRow(key: ValueKey(t.id), todo: t),
                  final Object key => SectionLabel(dayLabel(context, key as String, today)),
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _strip(List<Widget> pills) => SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
          itemCount: pills.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => pills[i],
        ),
      );
}
