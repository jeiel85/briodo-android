import 'dart:async' show unawaited;
import 'dart:developer' as dev;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb, LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/app_shell.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'providers/app_settings_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/todos_provider.dart';
import 'services/analytics_service.dart';

// Firebase Console > Authentication > Sign-in method > Google > Web SDK 구성
// 의 클라이언트 ID. Capacitor 시절부터 동일.
const String _googleServerClientId =
    '758825654936-hbi2uo4u34gqn8okvnnaqlm1ic43hfbc.apps.googleusercontent.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['Pretendard'],
      await rootBundle.loadString('assets/fonts/LICENSE-Pretendard.txt'),
    );
  });

  final (_, prefs) = await (
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    SharedPreferences.getInstance(),
  ).wait;
  unawaited(_initServices());

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const BrioDoApp(),
    ),
  );
}

/// 첫 화면을 기다리게 하지 않는 준비. 실패해도 할 일은 쓸 수 있다.
Future<void> _initServices() async {
  try {
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
  } catch (e, s) {
    dev.log('Analytics unavailable', error: e, stackTrace: s);
  }
  if (kIsWeb) return;
  try {
    await GoogleSignIn.instance.initialize(serverClientId: _googleServerClientId);
  } catch (e, s) {
    dev.log('Google sign-in unavailable', error: e, stackTrace: s);
  }
}

class BrioDoApp extends ConsumerWidget {
  const BrioDoApp({super.key, this.home});

  /// 테스트에서 바로 띄울 화면.
  final Widget? home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (mode, scale, accent) = ref.watch(
      appSettingsProvider.select((s) => (s.themeMode, s.fontScale, s.accentTheme)),
    );
    final field = BrioField.fromCode(accent);

    return MaterialApp(
      title: 'BrioDo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(field, Brightness.light),
      darkTheme: buildTheme(field, Brightness.dark),
      themeMode: switch (mode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      navigatorObservers: [if (home == null) AnalyticsService.instance.observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: _Scaled(MediaQuery.textScalerOf(context), scale)
              .clamp(minScaleFactor: 0.85, maxScaleFactor: 1.6),
        ),
        child: child!,
      ),
      home: home ?? const _Root(),
    );
  }
}

/// 기기의 글자 크기에 앱 설정의 배율을 곱한다. 예전에는 기기 설정이 무시됐다.
class _Scaled extends TextScaler {
  const _Scaled(this.system, this.factor);
  final TextScaler system;
  final double factor;

  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => system.textScaleFactor * factor;

  @override
  bool operator ==(Object other) =>
      other is _Scaled && other.system == system && other.factor == factor;

  @override
  int get hashCode => Object.hash(system, factor);
}

class _Root extends ConsumerStatefulWidget {
  const _Root();

  @override
  ConsumerState<_Root> createState() => _RootState();
}

class _RootState extends ConsumerState<_Root> {
  late bool _done =
      ref.read(sharedPreferencesProvider).getBool('onboarding.done') ?? false;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: context.motion(350),
        child: _done
            ? const AppShell()
            : OnboardingScreen(onDone: () => setState(() => _done = true)),
      );
}
