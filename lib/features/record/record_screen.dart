import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../data/achievements.dart';
import '../../domain/achievement.dart';
import '../../domain/record.dart';
import '../../providers/achievements_provider.dart';
import '../../providers/todos_provider.dart';
import '../day/day_ruler.dart';

/// 기록. 실제로 끝낸 날과 시각으로 센다.
class RecordScreen extends ConsumerWidget {
  const RecordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.brio;
    final l = context.l;
    final r = ref.watch(recordProvider);
    final today = ref.watch(todayProvider);
    final diff = r.weekTotal - r.lastWeekSoFar;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          FieldHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(l.recordThisWeek,
                      style: type(16, weight: 600, color: b.onField)),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${r.weekTotal}',
                        textScaler: TextScaler.noScaling,
                        style: type(112, weight: 800, color: b.onField, height: 0.92, tracking: -7)),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: Text(
                          diff == 0
                              ? l.sameAsLastWeek
                              : diff > 0
                                  ? l.moreThanLastWeek(diff)
                                  : l.lessThanLastWeek(-diff),
                          style: type(15, weight: 500, color: b.onField, height: 1.35),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _WeekBars(week: r.week, todayIndex: parseDateKey(today).weekday - 1),
              ],
            ),
          ),
          Centered(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _Figure(l.statsStreak, l.streakDays(r.streak))),
                      Expanded(child: _Figure(l.statsBest, l.streakDays(r.bestStreak))),
                      Expanded(child: _Figure(l.statsTotal, l.todosCount(r.total))),
                    ],
                  ),
                ),
                if (r.total == 0)
                  EmptyNote(title: l.recordEmpty, body: l.recordEmptyBody)
                else ...[
                  SectionLabel(l.recentWeeks),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _Heat(doneByDay: r.doneByDay, today: today),
                  ),
                  if (r.timedTotal > 0) ...[
                    SectionLabel(l.doneHours),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _Hours(r),
                    ),
                  ],
                  if (r.doneByTag.isNotEmpty) ...[
                    SectionLabel(l.fieldTags),
                    for (final t in r.doneByTag.take(6))
                      _TagBar(t.tag, t.done, r.doneByTag.first.done),
                  ],
                ],
                const _Badges(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: type(24, weight: 800, color: context.brio.ink, tracking: -0.8)),
            const SizedBox(height: 2),
            Text(label, style: type(13, weight: 500, color: context.brio.ink2)),
          ],
        ),
      );
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.week, required this.todayIndex});
  final List<int> week;
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final top = week.fold(1, (a, v) => v > a ? v : a);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, v) in week.indexed)
          Expanded(
            child: Semantics(
              label: '${DateFormat.EEEE(context.localeName).format(DateTime(2024, 1, 1 + i))}, ${context.l.todosCount(v)}',
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(v == 0 ? '' : '$v', style: type(13, weight: 700, color: b.onField)),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: v / top),
                    duration: context.motion(600),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, _) => Container(
                      width: 26,
                      height: 3 + 67 * t,
                      decoration: BoxDecoration(
                        color: b.onField.withValues(alpha: v == 0 ? 0.28 : 1),
                        borderRadius: BorderRadius.circular(t == 0 ? 2 : 7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(DateFormat.E(context.localeName).format(DateTime(2024, 1, 1 + i)),
                      maxLines: 1,
                      style: type(12,
                          weight: i == todayIndex ? 800 : 500, color: b.onField)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 최근 몇 주를 한 칸에 하루씩. 폭에 맞춰 주 수를 정한다.
class _Heat extends StatelessWidget {
  const _Heat({required this.doneByDay, required this.today});
  final Map<String, int> doneByDay;
  final String today;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return LayoutBuilder(builder: (context, box) {
      const gap = 3.0;
      final weeks = (box.maxWidth / 18).floor().clamp(12, 34);
      final cell = (box.maxWidth - gap * (weeks - 1)) / weeks;
      final monday = weekStartOf(parseDateKey(today));
      final first = addDays(monday, -7 * (weeks - 1));
      var sum = 0;
      for (var i = 0; i < weeks * 7; i++) {
        sum += doneByDay[dateKey(addDays(first, i))] ?? 0;
      }
      return Semantics(
        label: context.l.heatLabel(weeks, sum),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomPaint(
              size: Size(box.maxWidth, cell * 7 + gap * 6),
              painter: _HeatPainter(
                first: first,
                weeks: weeks,
                cell: cell,
                gap: gap,
                done: doneByDay,
                today: today,
                color: b.isDark ? b.action : b.ink,
                empty: b.sunken,
                ring: b.now,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(DateFormat.MMMd(context.localeName).format(first),
                    style: type(12, weight: 500, color: b.ink2)),
                Text(context.l.today, style: type(12, weight: 500, color: b.ink2)),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter({
    required this.first,
    required this.weeks,
    required this.cell,
    required this.gap,
    required this.done,
    required this.today,
    required this.color,
    required this.empty,
    required this.ring,
  });
  final DateTime first;
  final int weeks;
  final double cell, gap;
  final Map<String, int> done;
  final String today;
  final Color color, empty, ring;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < weeks * 7; i++) {
      final key = dateKey(addDays(first, i));
      if (key.compareTo(today) > 0) break;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH((i ~/ 7) * (cell + gap), (i % 7) * (cell + gap), cell, cell),
        Radius.circular(cell * 0.28),
      );
      final n = done[key] ?? 0;
      final fill = switch (n) {
        0 => empty,
        1 => Color.lerp(empty, color, 0.28)!,
        2 => Color.lerp(empty, color, 0.5)!,
        3 || 4 => Color.lerp(empty, color, 0.74)!,
        _ => color,
      };
      canvas.drawRRect(rect, Paint()..color = fill);
      if (key == today) {
        canvas.drawRRect(
          rect.deflate(0.8),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = ring,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HeatPainter o) =>
      o.done != done || o.today != today || o.cell != cell || o.color != color || o.empty != empty;
}

class _Hours extends StatelessWidget {
  const _Hours(this.r);
  final Record r;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final top = r.doneByHour.fold(1, (a, v) => v > a ? v : a);
    final peak = r.doneByHour.indexOf(top);
    final range = '${timeOfMinutes(peak * 60)}–${timeOfMinutes(peak * 60 + 59)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayRuler(
          color: b.ink,
          nowColor: b.now,
          height: 104,
          levels: [for (final v in r.doneByHour) v / top],
          semanticLabel: context.l.peakHour(range, top),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Text(context.l.peakHour(range, top),
              style: type(14, weight: 500, color: b.ink2)),
        ),
      ],
    );
  }
}

class _TagBar extends StatelessWidget {
  const _TagBar(this.tag, this.done, this.top);
  final String tag;
  final int done, top;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
        child: Row(
          children: [
            SizedBox(
              width: 104,
              child: Text('#$tag',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type(15, weight: 600, color: b.ink)),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (done / top).clamp(0.03, 1),
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: b.action,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text('$done', style: type(15, weight: 700, color: b.ink)),
          ],
        ),
      ),
    );
  }
}

IconData badgeIcon(String category) => switch (category) {
      AchievementCategory.streak => Icons.local_fire_department_outlined,
      AchievementCategory.completion => Icons.done_all_rounded,
      AchievementCategory.daily => Icons.wb_sunny_outlined,
      AchievementCategory.weekly => Icons.date_range_rounded,
      AchievementCategory.recurrence => Icons.repeat_rounded,
      AchievementCategory.tag => Icons.tag_rounded,
      AchievementCategory.subtask => Icons.checklist_rounded,
      AchievementCategory.priority => Icons.flag_outlined,
      AchievementCategory.calendar => Icons.calendar_month_outlined,
      AchievementCategory.notes => Icons.notes_rounded,
      AchievementCategory.special => Icons.celebration_outlined,
      _ => Icons.explore_outlined,
    };

class _Badges extends ConsumerStatefulWidget {
  const _Badges();

  @override
  ConsumerState<_Badges> createState() => _BadgesState();
}

class _BadgesState extends ConsumerState<_Badges> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final unlocked = ref.watch(achievementsProvider.select((s) => s.unlocked));
    final ordered = [
      for (final d in kAchievementDefs)
        if (unlocked.contains(d.id)) d,
      ...([
        for (final d in kAchievementDefs)
          if (!unlocked.contains(d.id)) d,
      ]..sort((a, b) => a.difficulty.compareTo(b.difficulty))),
    ];
    final shown = _all ? ordered : ordered.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          '${l.achievements}  ${ordered.where((d) => unlocked.contains(d.id)).length}/${kAchievementDefs.length}',
          trailing: TextButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(_all ? l.hide : l.showAll),
          ),
        ),
        for (final d in shown) _BadgeRow(d, unlocked.contains(d.id)),
      ],
    );
  }
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow(this.def, this.unlocked);
  final AchievementDef def;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return Semantics(
      container: true,
      label: unlocked ? context.l.badgeEarned : context.l.badgeLocked,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: unlocked ? b.field : b.sunken,
                shape: BoxShape.circle,
              ),
              child: Icon(badgeIcon(def.category),
                  size: 21, color: unlocked ? b.onField : b.ink3),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(def.name.forLocale(context.localeName),
                      style: type(16, weight: 600, color: unlocked ? b.ink : b.ink2)),
                  const SizedBox(height: 1),
                  Text(def.desc.forLocale(context.localeName),
                      style: type(13.5, color: b.ink2)),
                ],
              ),
            ),
            if (unlocked) Icon(Icons.check_rounded, size: 20, color: b.ink),
          ],
        ),
      ),
    );
  }
}
