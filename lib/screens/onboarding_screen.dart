import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../providers/todos_provider.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';

/// 첫 실행 시 온보딩 화면 — 차분한 매트 아이콘 웰 + 애니메이션 인디케이터.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool('onboarding.done', true);
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final l = AppLocalizations.of(context)!;

    final pages = [
      _OnboardPage(
        icon: Icons.check_rounded,
        title: l.onboardTitle1,
        body: l.onboardBody1,
        fill: t.brandFill,
        well: t.surfaceSubtle,
      ),
      _OnboardPage(
        icon: Icons.calendar_month_rounded,
        title: l.onboardTitle2,
        body: l.onboardBody2,
        fill: t.brandFill,
        well: t.surfaceSubtle,
      ),
      _OnboardPage(
        icon: Icons.cloud_done_rounded,
        title: l.onboardTitle3,
        body: l.onboardBody3,
        fill: t.success,
        well: t.surfaceSubtle,
      ),
      _OnboardPage(
        icon: Icons.bar_chart_rounded,
        title: l.onboardTitle4,
        body: l.onboardBody4,
        fill: t.warning,
        well: t.surfaceSubtle,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: BrioResponsiveCenter(
          maxWidth: 540,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'BrioDo',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: t.inkPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: _finish,
                      child: Text(l.onboardSkip),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pc,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: pages,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page ? t.brandFill : t.borderStrong,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () {
                    if (_page < pages.length - 1) {
                      _pc.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    } else {
                      _finish();
                    }
                  },
                  child: Text(
                    _page < pages.length - 1 ? l.onboardNext : l.onboardStart,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardPage extends StatelessWidget {
  const _OnboardPage({
    required this.icon,
    required this.title,
    required this.body,
    required this.fill,
    required this.well,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color fill;
  final Color well;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 148,
            height: 148,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: well,
              border: Border.all(color: t.borderSubtle),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
              ),
              child: Icon(icon, size: 46, color: Colors.white),
            ),
          ),
          const SizedBox(height: 36),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: t.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.5,
              color: t.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
