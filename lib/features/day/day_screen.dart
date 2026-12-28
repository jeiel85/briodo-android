import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../domain/todo.dart';
import '../../providers/todo_actions.dart';
import '../../providers/todos_provider.dart';
import '../compose/compose_sheet.dart';
import '../settings/settings_screen.dart';
import 'day_ruler.dart';
import 'todo_row.dart';

/// 하루. 위에는 그날의 모양(눈금자), 아래에는 시각 순서의 할 일.
class DayScreen extends ConsumerStatefulWidget {
  const DayScreen({super.key});

  @override
  ConsumerState<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends ConsumerState<DayScreen> {
  /// 방금 끝낸 줄. 획이 다 그어질 때까지 제자리에 둔 뒤 아래로 내린다.
  final _settling = <String>{};
  final _timers = <Timer>[];
  bool _showDone = false;
  bool _showOverdue = false;

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _hold(Todo t) {
    if (t.completed) return;
    setState(() => _settling.add(t.id));
    _timers.add(Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _settling.remove(t.id));
    }));
  }

  void _shift(int days) {
    HapticFeedback.selectionClick();
    ref.read(dayPickerProvider).select(shiftKey(ref.read(selectedDayProvider), days));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(todosStreamProvider);
    final day = ref.watch(selectedDayProvider);
    final today = ref.watch(todayProvider);
    final items = ref.watch(todosByDayProvider)[day] ?? const <Todo>[];
    final isToday = day == today;

    final live = [
      for (final t in items)
        if (!t.completed || _settling.contains(t.id)) t,
    ]..sort((a, b) => compareTodos(a.withCompletion(null), b.withCompletion(null)));
    final untimed = [for (final t in live) if (t.time.isEmpty) t];
    final timed = [for (final t in live) if (t.time.isNotEmpty) t];
    final done = [
      for (final t in items)
        if (t.completed && !_settling.contains(t.id)) t,
    ];
    final now = ref.watch(nowProvider);
    final nowText = timeOfMinutes(now.hour * 60 + now.minute);
    final before = isToday ? timed.where((t) => t.time.compareTo(nowText) <= 0).length : 0;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _DayHeader(day: day, items: items, onShift: _shift),
          ),
          SliverToBoxAdapter(child: _WeekStrip(day: day, onShift: _shift)),
          if (async.isLoading && !async.hasValue)
            const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2))
          else if (async.hasError)
            SliverToBoxAdapter(
              child: Centered(
                child: EmptyNote(
                  title: context.l.loadFailed,
                  body: context.l.loadFailedBody,
                  action: context.l.retry,
                  onAction: () => ref.invalidate(todosStreamProvider),
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Centered(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isToday) _overdue(context, today),
                    if (items.isEmpty)
                      EmptyNote(
                        title: isToday ? context.l.dayEmptyToday : context.l.dayEmpty,
                        body: context.l.dayEmptyBody,
                        action: context.l.addTodo,
                        onAction: () => openComposer(context),
                      ),
                    if (untimed.isNotEmpty) ...[
                      SectionLabel(context.l.anytime),
                      for (final t in untimed) _row(t),
                    ],
                    if (timed.isNotEmpty) ...[
                      SectionLabel(context.l.byTime),
                      for (final (i, t) in timed.indexed) ...[
                        if (isToday && i == before) _NowLine(nowText),
                        _row(t),
                      ],
                      if (isToday && before == timed.length) _NowLine(nowText),
                    ],
                    if (done.isNotEmpty) _done(context, done, all: live.isEmpty),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(Todo t) =>
      TodoRow(key: ValueKey(t.id), todo: t, onToggled: _hold);

  Widget _overdue(BuildContext context, String today) {
    final late = ref.watch(overdueProvider);
    if (late.isEmpty) return const SizedBox.shrink();
    final b = context.brio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Material(
        color: b.sunken,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _showOverdue = !_showOverdue),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(context.l.overdueCount(late.length),
                          style: type(15, weight: 600, color: b.ink)),
                    ),
                    AnimatedRotation(
                      turns: _showOverdue ? 0.5 : 0,
                      duration: context.motion(200),
                      child: Icon(Icons.expand_more_rounded, color: b.ink2),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        final undo = ref.read(todoActionsProvider).moveTo(late, today);
                        notify(context, context.l.overdueMoved(late.length), undo: undo);
                      },
                      child: Text(context.l.moveToday),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: context.motion(220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showOverdue
                  ? Column(children: [
                      for (final t in late)
                        TodoRow(key: ValueKey('late-${t.id}'), todo: t, showDay: true),
                    ])
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _done(BuildContext context, List<Todo> done, {required bool all}) {
    // 하루를 다 끝내면 끝낸 일이 곧 내용이다.
    final open = _showDone || all;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          context.l.doneCount(done.length),
          trailing: all
              ? null
              : TextButton(
                  onPressed: () => setState(() => _showDone = !_showDone),
                  child: Text(_showDone ? context.l.hide : context.l.show),
                ),
        ),
        if (open)
          for (final t in done) TodoRow(key: ValueKey(t.id), todo: t),
      ],
    );
  }
}

class _DayHeader extends ConsumerWidget {
  const _DayHeader({required this.day, required this.items, required this.onShift});
  final String day;
  final List<Todo> items;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.brio;
    final l = context.l;
    final today = ref.watch(todayProvider);
    final now = ref.watch(nowProvider);
    final d = parseDateKey(day);
    final isToday = day == today;
    final open = items.where((t) => !t.completed).toList();
    final minute = now.hour * 60 + now.minute;
    final next = !isToday
        ? null
        : open.where((t) => (minutesOf(t.time) ?? -1) >= minute).firstOrNull;

    String? following;
    final String status;
    if (items.isEmpty) {
      status = l.nothingPlanned;
    } else if (open.isEmpty) {
      status = l.allDone(items.length);
    } else if (next != null) {
      status = l.leftCount(open.length);
      following = l.nextUp(next.time, next.text);
    } else {
      status = l.leftCount(open.length);
    }

    return GestureDetector(
      onHorizontalDragEnd: (e) {
        final v = e.primaryVelocity ?? 0;
        if (v.abs() > 250) onShift(v < 0 ? 1 : -1);
      },
      child: FieldHeader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.localeName == 'en'
                        ? DateFormat('EEEE, MMMM', 'en').format(d)
                        : '${DateFormat.MMMM(context.localeName).format(d)}'
                            ' ${DateFormat.EEEE(context.localeName).format(d)}',
                    style: type(16, weight: 600, color: b.onField),
                  ),
                ),
                if (!isToday)
                  TextButton(
                    onPressed: () => ref.read(dayPickerProvider).backToToday(),
                    style: TextButton.styleFrom(foregroundColor: b.onField),
                    child: Text(l.goToday),
                  ),
                IconButton(
                  tooltip: l.settings,
                  onPressed: () => openSettings(context),
                  icon: Icon(Icons.settings_outlined, color: b.onField),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Semantics(
                  header: true,
                  label: dayLabel(context, day, today),
                  excludeSemantics: true,
                  child: AnimatedSwitcher(
                    duration: context.motion(220),
                    child: Text(
                      '${d.day}',
                      key: ValueKey(day),
                      textScaler: TextScaler.noScaling,
                      style: type(112, weight: 800, color: b.onField, height: 0.92, tracking: -7),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dayLabel(context, day, today),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(20, weight: 800, color: b.onField)),
                        const SizedBox(height: 2),
                        Text(status,
                            maxLines: following == null ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(15, weight: 500, color: b.onField, height: 1.35)),
                        if (following != null)
                          Text(following,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type(15, weight: 500, color: b.onField, height: 1.35)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DayRuler(
              // 날을 바꾸면 눈금자의 표시가 다시 자라난다.
              key: ValueKey(day),
              color: b.onField,
              nowColor: b.now,
              now: isToday ? minute : null,
              marks: [
                for (final t in items)
                  if (minutesOf(t.time) case final m?)
                    (
                      minute: m,
                      done: t.completed,
                      strong: t.priority == 'urgent' || t.priority == 'high',
                    ),
              ],
              semanticLabel: l.rulerLabel(items.where((t) => t.time.isNotEmpty).length),
              onTapAt: (m) => _openAt(context, m),
            ),
          ],
        ),
      ),
    );
  }

  /// 눈금자를 누르면 가까운 할 일을 열고, 빈 곳이면 그 시각으로 새로 적는다.
  void _openAt(BuildContext context, int minute) {
    Todo? nearest;
    var best = 31;
    for (final t in items) {
      final m = minutesOf(t.time);
      if (m == null) continue;
      if ((m - minute).abs() < best) {
        best = (m - minute).abs();
        nearest = t;
      }
    }
    if (nearest != null) {
      openComposer(context, edit: nearest);
    } else {
      openComposer(context,
          time: timeOfMinutes(((minute / 30).round() * 30).clamp(0, 1410)));
    }
  }
}

/// 한 주. 날마다 남은 일이 있으면 점, 다 끝냈으면 밑줄.
class _WeekStrip extends ConsumerWidget {
  const _WeekStrip({required this.day, required this.onShift});
  final String day;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.brio;
    final byDay = ref.watch(todosByDayProvider);
    final today = ref.watch(todayProvider);
    final monday = weekStartOf(parseDateKey(day));
    return GestureDetector(
      onHorizontalDragEnd: (e) {
        final v = e.primaryVelocity ?? 0;
        if (v.abs() > 250) onShift(v < 0 ? 7 : -7);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: b.line))),
        child: Centered(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(child: _cell(context, ref, addDays(monday, i), byDay, today)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, WidgetRef ref, DateTime d,
      Map<String, List<Todo>> byDay, String today) {
    final b = context.brio;
    final key = dateKey(d);
    final selected = key == day;
    final items = byDay[key] ?? const <Todo>[];
    final open = items.where((t) => !t.completed).length;
    final color = selected ? b.ink : b.ink2;
    return Semantics(
      button: true,
      selected: selected,
      label: '${DateFormat.MMMMEEEEd(context.localeName).format(d)}, ${context.l.leftCount(open)}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(dayPickerProvider).select(key);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Text(DateFormat.E(context.localeName).format(d),
                  maxLines: 1, style: type(12, weight: 500, color: color)),
              const SizedBox(height: 2),
              Text('${d.day}',
                  style: type(17,
                      weight: selected ? 800 : 500,
                      color: key == today ? b.now : color)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: context.motion(200),
                height: 4,
                width: selected ? 22 : (items.isEmpty ? 0 : (open == 0 ? 12 : 4)),
                decoration: BoxDecoration(
                  color: selected
                      ? b.ink
                      : (open == 0 ? b.ink3.withValues(alpha: 0.5) : b.ink2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NowLine extends StatelessWidget {
  const _NowLine(this.time);
  final String time;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return Semantics(
      label: '${context.l.now} $time',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 4, 20, 4),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: b.now, shape: BoxShape.circle),
            ),
            Expanded(child: Container(height: 2, color: b.now)),
            const SizedBox(width: 10),
            Text(time, style: type(15, weight: 700, color: b.now)),
          ],
        ),
      ),
    );
  }
}
