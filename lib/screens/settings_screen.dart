import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../l10n/app_localizations.dart';
import '../providers/app_settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/todos_provider.dart';
import '../services/analytics_service.dart';
import '../services/model_download_service.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';

/// 계정 / 외관(테마·액센트·글자크기) / 워크플로우·동기화 / 스마트 입력 / 언어 설정.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  Future<void> _login() async {
    final l = AppLocalizations.of(context)!;
    if (kIsWeb) {
      _snack(l.webNoGoogleLogin);
      return;
    }
    setState(() => _busy = true);
    try {
      final localRepo = ref.read(todosRepositoryProvider);
      final localBefore = await localRepo.snapshot();
      final hasLocal =
          localBefore.isNotEmpty && localRepo is LocalTodosRepository;

      bool migrate = false;
      if (hasLocal && mounted) {
        migrate = await _askMigrate(localBefore.length) ?? false;
      }

      final cred = await signInWithGoogle();
      unawaited(AnalyticsService.instance.logLogin());
      unawaited(AnalyticsService.instance.setUserId(cred.user?.uid));

      if (migrate) {
        final cloudRepo = ref.read(todosRepositoryProvider);
        await cloudRepo.bulkAdd(localBefore);
        if (localRepo is LocalTodosRepository) {
          await localRepo.clearAll();
        }
        _snack(l.snackLoginMigrated(localBefore.length));
      } else {
        _snack(l.snackLoginSuccess);
      }
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _snack(l.snackLoginFailed(e.code.name));
      }
    } catch (e) {
      _snack(l.snackLoginFailed(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    final l = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await signOutCompletely();
      unawaited(AnalyticsService.instance.setUserId(null));
      _snack(l.snackLogoutSuccess);
    } catch (e) {
      _snack(l.snackLogoutFailed(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _askMigrate(int count) {
    final l = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.migrateDialogTitle),
        content: Text(l.migrateDialogBody(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.migrateDeclineButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.migrateAcceptButton),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = context.brio;
    final user = ref.watch(authStateProvider).maybeWhen(
          data: (u) => u,
          orElse: () => null,
        );
    final loggedIn = user != null && !user.isAnonymous;
    final anonymous = user != null && user.isAnonymous;
    final settings = ref.watch(appSettingsProvider);
    final currentLocale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: BrioResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
          children: [
            _SectionHeader(l.account),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!loggedIn && !anonymous) ...[
                    Row(
                      children: [
                        _SettingsIconBadge(
                          icon: Icons.cloud_off_rounded,
                          color: t.inkSecondary,
                          soft: t.surfaceSubtle,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.notSignedIn,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: t.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l.notSignedInSubtitle,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: t.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _busy ? null : _login,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.login_rounded, size: 18),
                      label: Text(l.signInWithGoogle),
                    ),
                  ] else if (anonymous) ...[
                    Text(
                      l.anonymousAccount,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: t.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.anonymousSubtitle,
                      style: TextStyle(fontSize: 12, color: t.inkSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _busy ? null : _login,
                      icon: const Icon(Icons.link_rounded, size: 18),
                      label: Text(l.linkGoogle),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: t.brandFill,
                          ),
                          alignment: Alignment.center,
                          child: Builder(
                            builder: (_) {
                              final raw =
                                  (user.displayName ?? user.email ?? 'B').trim();
                              final ch = raw.isEmpty
                                  ? 'B'
                                  : raw.characters.first.toUpperCase();
                              return Text(
                                ch,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName ?? user.email ?? 'Google',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: t.inkPrimary,
                                ),
                              ),
                              if ((user.email ?? '').isNotEmpty)
                                Text(
                                  user.email!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: t.inkSecondary,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: t.successSoft,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l.syncedToCloud,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: t.successOnSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _busy ? null : _logout,
                          child: Text(l.signOut),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 10),
            _SectionHeader('외관 & 브랜드 컬러'),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.themeMode,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: t.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  BrioPillTabs<String>(
                    value: settings.themeMode,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setThemeMode(v),
                    items: [
                      ('system', l.themeSystem),
                      ('light', l.themeLight),
                      ('dark', l.themeDark),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '강조 색상',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: t.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final preset in BrioAccent.values)
                        _AccentSwatch(
                          preset: preset,
                          selected: settings.accentTheme == preset.code,
                          isDark: t.isDark,
                          onTap: () {
                            unawaited(HapticFeedback.selectionClick());
                            ref
                                .read(appSettingsProvider.notifier)
                                .setAccentTheme(preset.code);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.fontSize,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: t.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  BrioPillTabs<double>(
                    value: settings.fontScale,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setFontScale(v),
                    items: [
                      (0.9, l.fontSizeSmall),
                      (1.0, l.fontSizeMedium),
                      (1.15, l.fontSizeLarge),
                      (1.3, l.fontSizeXLarge),
                    ],
                  ),
                ],
              ),
            ),

            if (loggedIn) ...[
              const SizedBox(height: 10),
              const _SectionHeader('Google Calendar'),
              BrioCard(
                elevation: 1,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: _SettingsIconBadge(
                        icon: Icons.event_repeat_rounded,
                        color: t.inkSecondary,
                        soft: t.surfaceSubtle,
                      ),
                      title: Text(
                        l.calendarSync,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: t.inkPrimary,
                        ),
                      ),
                      subtitle: Text(
                        l.calendarSyncSubtitle,
                        style: TextStyle(fontSize: 12, color: t.inkSecondary),
                      ),
                      value: settings.calendarSyncEnabled,
                      onChanged: (v) => ref
                          .read(appSettingsProvider.notifier)
                          .setCalendarSyncEnabled(v),
                    ),
                    if (settings.calendarSyncEnabled)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.calendarNoTimePolicy,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: t.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            BrioPillTabs<String>(
                              value: settings.calendarSyncNoTime,
                              onChanged: (v) => ref
                                  .read(appSettingsProvider.notifier)
                                  .setCalendarSyncNoTime(v),
                              items: [
                                ('allday', l.calendarNoTimeAllday),
                                ('skip', l.calendarNoTimeSkip),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 10),
            _SectionHeader('${l.notifications} & ${l.completeMode}'),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  ListTile(
                    leading: _SettingsIconBadge(
                      icon: Icons.alarm_rounded,
                      color: t.inkSecondary,
                      soft: t.surfaceSubtle,
                    ),
                    title: Text(
                      l.allDayReminderTime,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: t.inkPrimary,
                      ),
                    ),
                    subtitle: Text(
                      l.allDayReminderTimeSubtitle,
                      style: TextStyle(fontSize: 12, color: t.inkSecondary),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: t.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${settings.allDayReminderHour.toString().padLeft(2, '0')}:${settings.allDayReminderMinute.toString().padLeft(2, '0')}',
                        style: BrioNumStyle.of(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: t.inkPrimary,
                        ),
                      ),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: settings.allDayReminderHour,
                          minute: settings.allDayReminderMinute,
                        ),
                      );
                      if (picked != null) {
                        await ref
                            .read(appSettingsProvider.notifier)
                            .setAllDayReminderTime(
                              hour: picked.hour,
                              minute: picked.minute,
                            );
                      }
                    },
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  SwitchListTile(
                    secondary: _SettingsIconBadge(
                      icon: Icons.notifications_active_outlined,
                      color: t.inkSecondary,
                      soft: t.surfaceSubtle,
                    ),
                    title: Text(
                      l.statusBarOngoing,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: t.inkPrimary,
                      ),
                    ),
                    subtitle: Text(
                      l.statusBarOngoingSubtitle,
                      style: TextStyle(fontSize: 12, color: t.inkSecondary),
                    ),
                    value: settings.statusBarOngoingEnabled,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setStatusBarOngoingEnabled(v),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.completeMode,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: t.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        BrioPillTabs<String>(
                          value: settings.completeMode,
                          onChanged: (v) => ref
                              .read(appSettingsProvider.notifier)
                              .setCompleteMode(v),
                          items: [
                            ('toggle', l.completeToggle),
                            ('delete', l.completeDelete),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            _SectionHeader(l.smartInputSettings),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.smartInputEngine,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: t.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  BrioPillTabs<String>(
                    value: settings.smartInputEngine,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setSmartInputEngine(v),
                    items: [
                      ('local', l.smartInputEngineLocal),
                      ('ondevice', '온디바이스 LLM'),
                    ],
                  ),
                  if (settings.smartInputEngine == 'ondevice') ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: t.warningSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        l.modelHardwareWarning,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: t.warningOnSoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Consumer(
                      builder: (context, ref, _) {
                        final downloadState = ref.watch(modelDownloadProvider);
                        final isModelDownloaded =
                            settings.onDeviceModelPath.isNotEmpty;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l.modelStatus,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: t.inkSecondary,
                                  ),
                                ),
                                if (downloadState.isDownloading)
                                  Text(
                                    l.modelStatusDownloading(
                                      (downloadState.progress * 100)
                                          .toStringAsFixed(1),
                                      (downloadState.downloadSpeedBytesPerSec /
                                              (1024 * 1024))
                                          .toStringAsFixed(2),
                                    ),
                                    style: BrioNumStyle.of(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: t.brand,
                                    ),
                                  )
                                else if (isModelDownloaded)
                                  Text(
                                    l.modelStatusReady,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: t.success,
                                    ),
                                  )
                                else
                                  Text(
                                    l.modelStatusNotDownloaded,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: t.inkMuted,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (downloadState.isDownloading) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: downloadState.progress,
                                  minHeight: 7,
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(modelDownloadProvider.notifier)
                                    .cancelDownload(),
                                icon: const Icon(Icons.close_rounded, size: 16),
                                label: Text(l.modelDownloadCancelButton),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: t.urgent,
                                  side: BorderSide(color: t.urgent),
                                ),
                              ),
                            ] else if (isModelDownloaded) ...[
                              FilledButton.icon(
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('모델 삭제'),
                                      content: const Text(
                                          '다운로드된 LLM 모델 파일을 기기에서 삭제하시겠습니까? 다시 사용하려면 재다운로드가 필요합니다.'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: Text(l.actionCancel),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          child: const Text('삭제'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    await ref
                                        .read(modelDownloadProvider.notifier)
                                        .deleteModel();
                                  }
                                },
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 16),
                                label: Text(l.modelDeleteButton),
                                style: FilledButton.styleFrom(
                                  backgroundColor: t.urgentSoft,
                                  foregroundColor: t.urgentOnSoft,
                                ),
                              ),
                            ] else ...[
                              TextFormField(
                                initialValue: settings.onDeviceModelUrl,
                                decoration: InputDecoration(
                                  labelText: l.modelDownloadUrl,
                                  hintText: l.modelDownloadUrlHint,
                                  isDense: true,
                                ),
                                style: const TextStyle(fontSize: 11.5),
                                onChanged: (v) => ref
                                    .read(appSettingsProvider.notifier)
                                    .setOnDeviceModelUrl(v.trim()),
                              ),
                              const SizedBox(height: 10),
                              if (downloadState.error != null) ...[
                                Text(
                                  downloadState.error!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: t.urgent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              FilledButton.icon(
                                onPressed: () => ref
                                    .read(modelDownloadProvider.notifier)
                                    .startDownload(),
                                icon: const Icon(
                                    Icons.download_for_offline_outlined,
                                    size: 17),
                                label: Text(l.modelDownloadButton),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 10),
            _SectionHeader(l.language),
            BrioCard(
              elevation: 1,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _LangTile(
                    label: l.languageSystem,
                    selected: currentLocale == null,
                    onTap: () => ref
                        .read(localeProvider.notifier)
                        .setLanguageCode(null),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _LangTile(
                    label: l.languageKorean,
                    selected: currentLocale?.languageCode == 'ko',
                    onTap: () => ref
                        .read(localeProvider.notifier)
                        .setLanguageCode('ko'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _LangTile(
                    label: l.languageEnglish,
                    selected: currentLocale?.languageCode == 'en',
                    onTap: () => ref
                        .read(localeProvider.notifier)
                        .setLanguageCode('en'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _LangTile(
                    label: l.languageJapanese,
                    selected: currentLocale?.languageCode == 'ja',
                    onTap: () => ref
                        .read(localeProvider.notifier)
                        .setLanguageCode('ja'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _LangTile(
                    label: l.languageChinese,
                    selected: currentLocale?.languageCode == 'zh',
                    onTap: () => ref
                        .read(localeProvider.notifier)
                        .setLanguageCode('zh'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: t.inkSecondary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _SettingsIconBadge extends StatelessWidget {
  const _SettingsIconBadge({
    required this.icon,
    required this.color,
    required this.soft,
  });

  final IconData icon;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 19, color: color),
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.preset,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final BrioAccent preset;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final swatchColor = isDark ? preset.darkFill : preset.lightFill;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? swatchColor : Colors.transparent,
                width: 2.2,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: swatchColor,
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            preset.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? t.inkPrimary : t.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _LangTile extends StatelessWidget {
  const _LangTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return ListTile(
      onTap: onTap,
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          color: selected ? t.brand : t.inkPrimary,
        ),
      ),
      trailing:
          selected ? Icon(Icons.check_circle_rounded, color: t.brand) : null,
    );
  }
}
