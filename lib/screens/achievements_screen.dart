import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/achievements.dart';
import '../models/achievement.dart';
import '../providers/achievements_provider.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';

/// 명예의 전당 — 차분한 매트 마스터리 카드 + 카테고리 필터 + 반응형 1/2열 배지 그리드.
class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<AchievementsScreen> createState() =>
      _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  String _filter = 'all';

  static const _topCategories = [
    ('all', '전체'),
    (AchievementCategory.completion, '성취'),
    (AchievementCategory.streak, '스트릭'),
    (AchievementCategory.special, '특별'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(achievementsProvider);
    final t = context.brio;
    final localeCode = ref.watch(localeProvider)?.languageCode ?? 'ko';

    final filtered = _filter == 'all'
        ? kAchievementDefs
        : kAchievementDefs.where((d) => d.category == _filter).toList();

    final unlockedCount =
        kAchievementDefs.where((d) => state.unlocked.contains(d.id)).length;
    final progress = unlockedCount / kAchievementDefs.length;
    final twoCols = MediaQuery.sizeOf(context).width >= 600;

    final body = CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                if (!widget.embedded)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '명예의 전당',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: t.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                BrioCard(
                  elevation: 1,
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '업적 달성률',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: t.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$unlockedCount / ${kAchievementDefs.length} 배지',
                              style: BrioNumStyle.of(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: t.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor: t.surfaceSubtle,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(t.brandFill),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      BrioProgressRing(
                        progress: progress,
                        size: 56,
                        strokeWidth: 5.0,
                        center: Text(
                          '${(progress * 100).round()}%',
                          style: BrioNumStyle.of(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: t.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                BrioPillTabs<String>(
                  value: _filter,
                  onChanged: (v) => setState(() => _filter = v),
                  items: _topCategories.toList(),
                ),
              ],
            ),
          ),
        ),
        if (twoCols)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 86,
              ),
              itemCount: filtered.length,
              itemBuilder: (_, i) => _BadgeCard(
                def: filtered[i],
                unlocked: state.unlocked.contains(filtered[i].id),
                localeCode: localeCode,
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _BadgeCard(
                def: filtered[i],
                unlocked: state.unlocked.contains(filtered[i].id),
                localeCode: localeCode,
              ),
            ),
          ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('업적')),
      body: BrioResponsiveCenter(child: body),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.def,
    required this.unlocked,
    required this.localeCode,
  });

  final AchievementDef def;
  final bool unlocked;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return BrioCard(
      backgroundColor: unlocked ? t.surface : t.surface.withValues(alpha: 0.6),
      borderColor: unlocked ? t.borderStrong : t.borderSubtle,
      elevation: unlocked ? 1 : 0,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: t.surfaceSubtle,
            ),
            alignment: Alignment.center,
            child: Opacity(
              opacity: unlocked ? 1.0 : 0.35,
              child: Text(def.icon, style: const TextStyle(fontSize: 21)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  def.name.forLocale(localeCode),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: unlocked ? t.inkPrimary : t.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  def.desc.forLocale(localeCode),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: unlocked ? t.inkSecondary : t.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: unlocked ? t.successSoft : t.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              unlocked ? '달성' : '잠김',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: unlocked ? t.successOnSoft : t.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
