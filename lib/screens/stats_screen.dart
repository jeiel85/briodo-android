import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../providers/todos_provider.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';

/// 차분하고 명료한 매트 대시보드 — 스트릭/누적/완료율 + 주간 막대 + 12주 기여 그래프 + 상위 태그.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final t = context.brio;
    final todosAsync = ref.watch(todosStreamProvider);

    final body = todosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l.errorPrefix(e.toString()))),
      data: (_) {
        final s = ref.watch(todoStatsSummaryProvider);
        final ratePct = (s.completionRate * 100).round();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          children: [
            if (!embedded)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '활동 통계',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: t.inkPrimary,
                  ),
                ),
              ),
            // 균일한 매트 서피스 카드 + 절제된 아이콘 배지
            Row(
              children: [
                Expanded(
                  child: _HeroStatCard(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: t.warning,
                    label: '현재 스트릭',
                    value: '${s.streak}일',
                    sub: s.bestStreak > 0
                        ? '최고 기록 ${s.bestStreak}일'
                        : '오늘 첫 완료에 도전',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroStatCard(
                    icon: Icons.task_alt_rounded,
                    iconColor: t.brand,
                    label: '누적 완료',
                    value: '${s.totalDone}개',
                    sub: '전체 ${s.totalCount}개 중 $ratePct%',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniKpiCard(label: '이번 주', value: '${s.weekDone}개'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniKpiCard(label: '이번 달', value: '${s.monthDone}개'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniKpiCard(label: '완료율', value: '$ratePct%'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '이번 주 활동',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: t.inkPrimary,
                        ),
                      ),
                      Text(
                        '총 ${s.weekDone}건',
                        style: BrioNumStyle.of(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 144,
                    child: _WeeklyBars(
                      values: s.weeklyDone,
                      todayWeekday: DateTime.now().weekday,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.all(18),
              child: BrioContributionGraph(dailyCounts: s.dailyDoneCounts),
            ),
            if (s.tagStats.isNotEmpty) ...[
              const SizedBox(height: 14),
              BrioCard(
                elevation: 1,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '태그별 집중도',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: t.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < s.tagStats.take(5).length; i++) ...[
                      _TagBarRow(stat: s.tagStats[i]),
                      if (i != s.tagStats.take(5).length - 1)
                        const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );

    if (embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(l.stats)),
      body: BrioResponsiveCenter(child: body),
    );
  }
}

class _HeroStatCard extends StatelessWidget {
  const _HeroStatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return BrioCard(
      elevation: 1,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: t.surfaceSubtle,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t.inkSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: BrioNumStyle.of(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: t.inkPrimary,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: BrioNumStyle.of(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: t.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniKpiCard extends StatelessWidget {
  const _MiniKpiCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return BrioCard(
      elevation: 1,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: t.inkSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: BrioNumStyle.of(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: t.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({required this.values, required this.todayWeekday});

  final List<int> values;
  final int todayWeekday;

  static const _labels = ['월', '화', '수', '목', '금', '토', '일'];

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final maxVal = values.fold<int>(0, (a, b) => a > b ? a : b);
    final peak = maxVal == 0 ? 1 : maxVal;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  values[i] > 0 ? '${values[i]}' : '',
                  style: BrioNumStyle.of(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: (i + 1 == todayWeekday)
                        ? t.inkPrimary
                        : t.inkSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: (values[i] / peak * 92).clamp(8.0, 92.0),
                  ),
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  builder: (_, h, _) => Container(
                    width: 22,
                    height: h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(7),
                      color: values[i] == 0
                          ? t.surfaceSubtle
                          : (i + 1 == todayWeekday)
                              ? t.brandFill
                              : t.brandFill.withValues(alpha: 0.48),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (i + 1 == todayWeekday)
                        ? t.surfaceSubtle
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _labels[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: (i + 1 == todayWeekday)
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: (i + 1 == todayWeekday)
                          ? t.inkPrimary
                          : t.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TagBarRow extends StatelessWidget {
  const _TagBarRow({required this.stat});
  final TagStat stat;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            BrioTagChip(tag: stat.tag),
            const Spacer(),
            Text(
              '${stat.done}/${stat.total} · ${(stat.progress * 100).round()}%',
              style: BrioNumStyle.of(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: t.inkSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: stat.progress),
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            builder: (_, val, _) => LinearProgressIndicator(
              value: val,
              minHeight: 6,
              backgroundColor: t.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(t.brandFill),
            ),
          ),
        ),
      ],
    );
  }
}
