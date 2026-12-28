import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/achievements_provider.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/todos_provider.dart';
import '../../services/home_widget_service.dart';
import '../../services/notifications_service.dart';

/// 화면 밖(알림·위젯)에 쓸 문구. 화면과 같은 언어를 쓴다.
final serviceTextProvider = Provider<AppLocalizations>((ref) {
  final code = ref.watch(localeProvider)?.languageCode ??
      PlatformDispatcher.instance.locale.languageCode;
  return lookupAppLocalizations(
    AppLocalizations.supportedLocales.firstWhere(
      (l) => l.languageCode == code,
      // MaterialApp이 지원하지 않는 언어에서 고르는 것과 같은 첫 언어.
      orElse: () => AppLocalizations.supportedLocales.first,
    ),
  );
});

/// 알림 채널의 이름을 화면 언어에 맞춘다.
final notificationChannelsProvider = Provider<void>((ref) {
  unawaited(NotificationsService.instance.createChannels(ref.watch(serviceTextProvider)));
});

/// 할 일 목록이 바뀌면 예약 알림·상주 알림·홈 위젯·업적을 목록에 맞춘다.
///
/// 할 일을 바꾸는 쪽이 하나하나 알리지 않는다. 다른 기기에서 고친 일도 목록으로 들어오므로 같은 길을 탄다.
final deviceSyncProvider = Provider<void>((ref) {
  final async = ref.watch(todosStreamProvider);
  // 목록을 아직 읽지 못했는데 맞추면 걸려 있던 알림이 모두 지워진다.
  if (!async.hasValue || async.isLoading) return;
  final todos = async.requireValue;
  final settings = ref.watch(appSettingsProvider);
  final l = ref.watch(serviceTextProvider);
  final byDay = ref.watch(todosByDayProvider);
  final today = ref.watch(todayProvider);

  // 연달아 바뀔 때마다 기기를 부르지 않는다.
  final timer = Timer(const Duration(milliseconds: 400), () {
    final notifications = NotificationsService.instance;
    unawaited(notifications.sync(todos, settings, l));
    unawaited(notifications.syncOngoing(
      settings.statusBarOngoingEnabled
          ? [
              for (final t in byDay[today] ?? const [])
                if (!t.completed) t,
            ]
          : null,
      l,
    ));
    unawaited(HomeWidgetService.instance.update(byDay, today, l));
    unawaited(ref.read(achievementsProvider.notifier).checkAgainst(todos));
  });
  ref.onDispose(timer.cancel);
});
