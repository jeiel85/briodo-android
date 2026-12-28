import 'dart:async';
import 'dart:developer' as dev;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/day.dart';
import '../domain/todo.dart';
import '../l10n/app_localizations.dart';
import '../providers/app_settings_provider.dart';

/// [todo]의 알림이 울릴 시각. 알림이 없거나 이미 끝낸 일이면 null.
/// 시각 없는 일은 설정의 종일 알림 시각에 울린다.
DateTime? reminderTimeFor(Todo todo, AppSettings settings) {
  if (todo.completed || todo.reminderOffset < 0) return null;
  final day = tryParseDateKey(todo.date);
  if (day == null) return null;
  final minutes = minutesOf(todo.time);
  if (minutes == null) {
    return DateTime(day.year, day.month, day.day, settings.allDayReminderHour,
        settings.allDayReminderMinute);
  }
  return DateTime(day.year, day.month, day.day, 0, minutes - todo.reminderOffset);
}

typedef PlannedReminder = ({DateTime when, String title, String body, String priority});

/// 기기 알림. 채널 이름은 1.1.x부터 쓰던 것이라 바꾸지 않는다(사용자가 채널별로 정한 소리가 풀린다).
class NotificationsService {
  NotificationsService._();
  static final instance = NotificationsService._();

  static const _ongoingId = 999999;
  static const _ongoingChannel = 'briodo_ongoing';

  /// 안드로이드는 앱마다 예약 알람을 500개까지만 받는다. 가까운 것부터 이만큼만 걸고, 앱을 열 때마다 다시 채운다.
  static const _maxScheduled = 200;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;

  /// 이 기기에 걸려 있는 알림. 처음에는 플러그인에게 물어 채운다.
  Map<String, PlannedReminder?>? _scheduled;
  Future<void> _queue = Future.value();

  /// 알림을 눌러 들어온 할 일 id.
  final _opened = StreamController<String>.broadcast();
  Stream<String> get opened => _opened.stream;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> _init() => _ready ??= () async {
        if (!_supported) return false;
        try {
          await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('@drawable/ic_notification'),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
            onDidReceiveNotificationResponse: (r) {
              final id = r.payload;
              if (id != null && id.isNotEmpty) _opened.add(id);
            },
          );
          return true;
        } catch (e, s) {
          dev.log('Notifications unavailable', error: e, stackTrace: s);
          return false;
        }
      }();

  /// 알림을 눌러 앱이 켜졌으면 그 할 일의 id.
  Future<String?> launchedFrom() async {
    if (!await _init()) return null;
    final d = await _plugin.getNotificationAppLaunchDetails();
    return d?.didNotificationLaunchApp == true
        ? d!.notificationResponse?.payload
        : null;
  }

  /// 설정한 언어로 채널 이름을 붙인다.
  Future<void> createChannels(AppLocalizations l) async {
    if (!await _init()) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final p in const ['urgent', 'high', 'medium', 'low']) {
      await android.createNotificationChannel(AndroidNotificationChannel(
        'briodo_$p',
        l.channelReminder(_label(l, p)),
        importance: _importance(p),
      ));
    }
    await android.createNotificationChannel(AndroidNotificationChannel(
      _ongoingChannel,
      l.statusBarOngoing,
      importance: Importance.min,
      showBadge: false,
    ));
  }

  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return (await Permission.notification.request()).isGranted;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, badge: true, sound: true) ??
        false;
  }

  static int notificationIdFor(String todoId) {
    var h = 0;
    for (final code in todoId.codeUnits) {
      h = (h * 31 + code) & 0x7fffffff;
    }
    return h;
  }

  /// 걸려 있는 알림을 [todos]에 맞춘다. 다른 기기에서 고친 일도 여기서 따라온다.
  Future<void> sync(List<Todo> todos, AppSettings settings, AppLocalizations l) =>
      _queue = _queue.then((_) async {
        if (!await _init()) return;
        try {
          await _sync(plan(todos, settings, DateTime.now()), l);
        } catch (e, s) {
          // 다음 변경 때 처음부터 다시 맞춘다.
          _scheduled = null;
          dev.log('Reminder sync failed', error: e, stackTrace: s);
        }
      });

  @visibleForTesting
  static Map<String, PlannedReminder> plan(
    List<Todo> todos,
    AppSettings settings,
    DateTime now,
  ) {
    final upcoming = <(String, PlannedReminder)>[
      for (final t in todos)
        if (reminderTimeFor(t, settings) case final at?
            when at.isAfter(now))
          (
            t.id,
            (
              when: at,
              title: t.text,
              body: t.description.isEmpty ? t.time : t.description,
              priority: t.priority,
            ),
          ),
    ]..sort((a, b) => a.$2.when.compareTo(b.$2.when));
    return {for (final (id, p) in upcoming.take(_maxScheduled)) id: p};
  }

  Future<void> _sync(Map<String, PlannedReminder> wanted, AppLocalizations l) async {
    final current = _scheduled ??= {
      for (final p in await _plugin.pendingNotificationRequests())
        if ((p.payload ?? '').isNotEmpty) p.payload!: null,
    };
    for (final id in current.keys.toList()) {
      if (wanted.containsKey(id)) continue;
      await _plugin.cancel(id: notificationIdFor(id));
      current.remove(id);
    }
    // 안드로이드 12에서는 사용자가 정확한 알람을 끌 수 있고, 그러면 정확한 예약이 모두 거절된다.
    // 몇 분 늦더라도 울리는 쪽을 고른다.
    final exact = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications() ??
        true;
    for (final MapEntry(key: id, value: p) in wanted.entries) {
      if (current[id] == p) continue;
      await _plugin.zonedSchedule(
        id: notificationIdFor(id),
        title: p.title,
        body: p.body,
        // 한 번 울리는 알림이라 순간만 맞으면 된다. UTC로 넘기면 시간대 표를 읽지 않아도 된다.
        scheduledDate: tz.TZDateTime.from(p.when, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'briodo_${_known(p.priority)}',
            l.channelReminder(_label(l, p.priority)),
            importance: _importance(p.priority),
            priority: switch (p.priority) {
              'urgent' => Priority.max,
              'high' => Priority.high,
              'low' => Priority.low,
              _ => Priority.defaultPriority,
            },
            category: AndroidNotificationCategory.reminder,
            color: const Color(0xFF0F2A20),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: id,
      );
      current[id] = p;
    }
  }

  /// 상태바에 오늘 남은 일을 띄워 둔다. [open]이 null이면 거둔다.
  Future<void> syncOngoing(List<Todo>? open, AppLocalizations l) async {
    if (!await _init()) return;
    try {
      if (open == null) return await _plugin.cancel(id: _ongoingId);
      await _plugin.show(
        id: _ongoingId,
        title: open.isEmpty ? l.dayEmptyToday : l.leftCount(open.length),
        body: open.isEmpty
            ? null
            : [open.first.time, open.first.text].where((s) => s.isNotEmpty).join('  '),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _ongoingChannel,
            l.statusBarOngoing,
            importance: Importance.min,
            priority: Priority.min,
            ongoing: true,
            autoCancel: false,
            showWhen: false,
            onlyAlertOnce: true,
            category: AndroidNotificationCategory.status,
          ),
        ),
      );
    } catch (e, s) {
      dev.log('Ongoing notification failed', error: e, stackTrace: s);
    }
  }

  static String _known(String p) =>
      const {'urgent', 'high', 'low'}.contains(p) ? p : 'medium';

  static String _label(AppLocalizations l, String p) => switch (p) {
        'urgent' => l.priorityUrgent,
        'high' => l.priorityHigh,
        'low' => l.priorityLow,
        _ => l.priorityMedium,
      };

  static Importance _importance(String p) => switch (p) {
        'urgent' => Importance.max,
        'high' => Importance.high,
        'low' => Importance.low,
        _ => Importance.defaultImportance,
      };
}
