import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../data/account.dart';
import '../../data/todos_repository.dart';
import '../../domain/todo.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/todos_provider.dart';
import '../../services/analytics_service.dart';
import '../../services/calendar_sync_service.dart';
import '../../services/notifications_service.dart';
import 'ai_settings_section.dart';

void openSettings(BuildContext context) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'settings'),
        builder: (_) => const SettingsScreen(),
      ),
    );

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  /// 계정 일을 하나씩 처리한다. 사용자가 직접 닫은 창은 실패로 알리지 않는다.
  Future<void> _run(Future<void> Function() job, String Function(String) failed) async {
    if (_busy) return;
    setState(() => _busy = true);
    // 계정이 바뀌면 되돌릴 수 없으므로 남아 있던 '실행 취소'를 거둔다.
    ScaffoldMessenger.of(context).clearSnackBars();
    try {
      await job();
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled && mounted) {
        notify(context, failed(e.description ?? e.code.name));
      }
    } catch (e, s) {
      dev.log('Account action failed', error: e, stackTrace: s);
      if (mounted) notify(context, failed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _ask({
    required String title,
    required String body,
    required String yes,
    required String no,
    bool danger = false,
  }) =>
      showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
            FilledButton(
              style: danger
                  ? FilledButton.styleFrom(
                      backgroundColor: ctx.brio.danger,
                      foregroundColor: Theme.of(ctx).colorScheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(yes),
            ),
          ],
        ),
      );

  Future<void> _signIn() => _run(() async {
        final l = context.l;
        final repo = ref.read(todosRepositoryProvider);
        var carry = const <Todo>[];
        if (repo is LocalTodosRepository) {
          final mine = await repo.snapshot();
          if (mine.isNotEmpty) {
            if (!mounted) return;
            final move = await _ask(
              title: l.migrateDialogTitle,
              body: l.migrateDialogBody(mine.length),
              yes: l.migrateAcceptButton,
              no: l.migrateDeclineButton,
            );
            if (move == null) return;
            if (move) carry = mine;
          }
        }
        try {
          final r = await signInWithGoogle(
            carry: carry,
            clearSource: repo is LocalTodosRepository ? repo.clear : null,
          );
          unawaited(AnalyticsService.instance.logLogin());
          unawaited(AnalyticsService.instance.setUserId(r.user.uid));
          if (mounted) {
            notify(context, r.moved > 0 ? l.snackLoginMigrated(r.moved) : l.snackLoginSuccess);
          }
        } on ImportFailure catch (e, s) {
          dev.log('Import failed', error: e.cause, stackTrace: s);
          if (mounted) notify(context, l.importFailed);
        }
      }, context.l.snackLoginFailed);

  static const _policyUrl = 'https://jeiel85.github.io/briodo-android/privacy-policy.html';

  Future<void> _openPolicy() async {
    bool? opened;
    try {
      opened = await const MethodChannel('app.briodo/links').invokeMethod<bool>('open', _policyUrl);
    } on MissingPluginException {
      opened = false;
    }
    // 열 브라우저가 없으면 주소라도 보여 준다.
    if (opened != true && mounted) notify(context, _policyUrl);
  }

  Future<void> _signOut() => _run(() async {
        final l = context.l;
        await signOutCompletely();
        CalendarSyncService.instance.reset();
        await ref.read(appSettingsProvider.notifier).setCalendarSyncEnabled(false);
        unawaited(AnalyticsService.instance.setUserId(null));
        if (mounted) notify(context, l.snackLogoutSuccess);
      }, context.l.snackLogoutFailed);

  Future<void> _deleteAccount() async {
    final l = context.l;
    final ok = await _ask(
      title: l.deleteAccountTitle,
      body: l.deleteAccountBody,
      yes: l.deleteAccountConfirm,
      no: l.actionCancel,
      danger: true,
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      await deleteAccount();
      CalendarSyncService.instance.reset();
      await ref.read(appSettingsProvider.notifier).setCalendarSyncEnabled(false);
      if (mounted) notify(context, l.deleteAccountDone);
    }, l.deleteAccountFailed);
  }

  Future<void> _setCalendar(bool on) => _run(() async {
        final l = context.l;
        if (on && !await CalendarSyncService.instance.authorize()) {
          if (mounted) notify(context, l.calendarDenied);
          return;
        }
        await ref.read(appSettingsProvider.notifier).setCalendarSyncEnabled(on);
      }, context.l.calendarFailed);

  Future<void> _setOngoing(bool on) async {
    if (on && !await NotificationsService.instance.requestPermission()) {
      if (mounted) notify(context, context.l.reminderBlocked);
      return;
    }
    await ref.read(appSettingsProvider.notifier).setStatusBarOngoingEnabled(on);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final l = context.l;
    final s = ref.watch(appSettingsProvider);
    final set = ref.read(appSettingsProvider.notifier);
    final user = ref.watch(authStateProvider).value;
    final linked = user != null && !user.isAnonymous;
    final locale = ref.watch(localeProvider)?.languageCode ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        children: [
          Centered(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_busy) const LinearProgressIndicator(minHeight: 2),
                SectionLabel(l.account),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        linked
                            ? (user.email ?? user.displayName ?? l.syncedToCloud)
                            : user != null
                                ? l.anonymousAccount
                                : l.deviceOnly,
                        style: type(18, weight: 700, color: b.ink),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        linked
                            ? l.syncedSubtitle
                            : user != null
                                ? l.anonymousSubtitle
                                : l.notSignedInSubtitle,
                        style: type(14, color: b.ink2, height: 1.45),
                      ),
                      const SizedBox(height: 12),
                      if (!linked)
                        FilledButton(
                          onPressed: _busy
                              ? null
                              : kIsWeb
                                  ? () => notify(context, l.webNoGoogleLogin)
                                  : _signIn,
                          child: Text(user != null ? l.linkGoogle : l.signInWithGoogle),
                        )
                      else
                        OutlinedButton(
                          onPressed: _busy ? null : _signOut,
                          child: Text(l.signOut),
                        ),
                    ],
                  ),
                ),
                SectionLabel(l.look),
                _Choice<String>(
                  title: l.themeMode,
                  value: s.themeMode,
                  options: [
                    ('system', l.themeSystem),
                    ('light', l.themeLight),
                    ('dark', l.themeDark),
                  ],
                  onPick: set.setThemeMode,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.fieldColor, style: type(16, weight: 500, color: b.ink)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final f in BrioField.values)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _Swatch(
                                  field: f,
                                  label: _fieldName(context, f),
                                  selected: BrioField.fromCode(s.accentTheme) == f,
                                  onTap: () => set.setAccentTheme(f.code),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                _Choice<double>(
                  title: l.fontSize,
                  value: s.fontScale,
                  options: [
                    (0.9, l.fontSizeSmall),
                    (1.0, l.fontSizeMedium),
                    (1.1, l.fontSizeLarge),
                    (1.25, l.fontSizeXLarge),
                  ],
                  onPick: set.setFontScale,
                ),
                _Choice<String>(
                  title: l.language,
                  value: locale,
                  options: const [
                    ('', null),
                    ('ko', '한국어'),
                    ('en', 'English'),
                    ('ja', '日本語'),
                    ('zh', '中文'),
                  ].map((o) => (o.$1, o.$2 ?? l.languageSystem)).toList(),
                  onPick: (v) => ref.read(localeProvider.notifier).setLanguageCode(v),
                ),
                SectionLabel(l.notifications),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  title: Text(l.allDayReminderTime, style: type(16, weight: 500, color: b.ink)),
                  subtitle: Text(l.allDayReminderTimeSubtitle, style: type(13.5, color: b.ink2)),
                  trailing: Text(
                    timeOfMinutes(s.allDayReminderHour * 60 + s.allDayReminderMinute),
                    style: type(18, weight: 700, color: b.ink),
                  ),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime:
                          TimeOfDay(hour: s.allDayReminderHour, minute: s.allDayReminderMinute),
                    );
                    if (t != null) await set.setAllDayReminderTime(hour: t.hour, minute: t.minute);
                  },
                ),
                _Switch(
                  title: l.statusBarOngoing,
                  body: l.statusBarOngoingSubtitle,
                  value: s.statusBarOngoingEnabled,
                  onChanged: _setOngoing,
                ),
                SectionLabel(l.tasks),
                _Switch(
                  title: l.completeDeletes,
                  body: l.completeDeletesBody,
                  value: s.completeMode == 'delete',
                  onChanged: (v) => set.setCompleteMode(v ? 'delete' : 'toggle'),
                ),
                if (linked) ...[
                  _Switch(
                    title: l.calendarSync,
                    body: l.calendarSyncSubtitle,
                    value: s.calendarSyncEnabled,
                    onChanged: _busy ? null : _setCalendar,
                  ),
                  if (s.calendarSyncEnabled) ...[
                    ValueListenableBuilder<bool>(
                      valueListenable: CalendarSyncService.instance.failed,
                      builder: (_, failed, _) => failed
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                              child: Text(l.calendarLastFailed,
                                  style: type(13.5, weight: 500, color: b.danger)),
                            )
                          : const SizedBox.shrink(),
                    ),
                    _Switch(
                      title: l.calendarNoTimeAllday,
                      value: s.calendarSyncNoTime == 'allday',
                      onChanged: (v) => set.setCalendarSyncNoTime(v ? 'allday' : 'skip'),
                    ),
                  ],
                ],
                if (!kIsWeb) ...[
                  SectionLabel(l.smartInputSettings),
                  const AiSettingsSection(),
                ],
                if (user != null) ...[
                  SectionLabel(l.accountData),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        style: TextButton.styleFrom(foregroundColor: b.danger),
                        onPressed: _busy ? null : _deleteAccount,
                        child: Text(l.deleteAccountTitle),
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 40),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      TextButton(onPressed: _openPolicy, child: Text(l.privacyPolicy)),
                      TextButton(
                        onPressed: () => showLicensePage(
                          context: context,
                          applicationName: 'BrioDo',
                        ),
                        child: Text(l.licenses),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _fieldName(BuildContext context, BrioField f) => switch (f) {
        BrioField.mint => context.l.colorMint,
        BrioField.sky => context.l.colorSky,
        BrioField.iris => context.l.colorIris,
        BrioField.peach => context.l.colorPeach,
        BrioField.stone => context.l.colorStone,
      };
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.value,
    required this.options,
    required this.onPick,
  });
  final String title;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: type(16, weight: 500, color: context.brio.ink)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (v, label) in options)
                  Pill(label: label, selected: v == value, onTap: () => onPick(v)),
              ],
            ),
          ],
        ),
      );
}

class _Switch extends StatelessWidget {
  const _Switch({required this.title, this.body, required this.value, required this.onChanged});
  final String title;
  final String? body;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        title: Text(title, style: type(16, weight: 500, color: context.brio.ink)),
        subtitle: body == null
            ? null
            : Text(body!, style: type(13.5, color: context.brio.ink2, height: 1.4)),
        value: value,
        onChanged: onChanged,
      );
}

/// 색 견본. 그 색면 위에 실제로 놓일 숫자를 함께 보여 준다.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.field,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final BrioField field;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final preview = Brio.of(field, b.isDark ? Brightness.dark : Brightness.light);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: preview.field,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? b.ink : Colors.transparent,
                width: 2.4,
              ),
            ),
            child: Text(
              '${DateTime.now().day}',
              textScaler: TextScaler.noScaling,
              style: type(24, weight: 800, color: preview.onField),
            ),
          ),
        ),
      ),
    );
  }
}
