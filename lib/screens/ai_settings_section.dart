import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../providers/app_settings_provider.dart';
import '../providers/todos_provider.dart' show dateKey;
import '../services/ai/ai_model_catalog.dart';
import '../services/ai/on_device_llm.dart';
import '../services/model_download_service.dart';
import '../services/todo_parser.dart';
import '../theme.dart';
import '../widgets/brio_components.dart';

String _sizeLabel(int bytes) {
  final gb = bytes / (1024 * 1024 * 1024);
  if (gb >= 1) return '${gb.toStringAsFixed(1)} GB';
  return '${(bytes / (1024 * 1024)).round()} MB';
}

/// 설정 화면의 "자연어 해석" 카드: 해석 방식, 모델 고르기·받기·지우기, 해석 시험.
class AiSettingsSection extends ConsumerStatefulWidget {
  const AiSettingsSection({super.key});

  @override
  ConsumerState<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends ConsumerState<AiSettingsSection> {
  @override
  void initState() {
    super.initState();
    // 파일이 사라졌거나 예전 형식의 모델이면 "받지 않음"으로 되돌린다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(modelDownloadProvider.notifier).checkModelExists();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final useModel = settings.smartInputEngine == 'ondevice';

    return BrioCard(
      elevation: 1,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Label(l.smartInputEngine),
          const SizedBox(height: 8),
          BrioPillTabs<String>(
            value: settings.smartInputEngine,
            onChanged: notifier.setSmartInputEngine,
            items: [
              ('local', l.smartInputEngineLocal),
              ('ondevice', l.smartInputEngineOndevice),
            ],
          ),
          if (useModel) ...[
            const SizedBox(height: 12),
            Text(
              '${l.aiIntro} ${l.modelHardwareWarning}',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: t.inkSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _ModelPicker(settings: settings),
            const SizedBox(height: 14),
            const _ModelStatus(),
            if (settings.onDeviceModelPath.isNotEmpty) ...[
              Divider(height: 28, color: t.borderSubtle),
              const _InterpretTrial(),
            ],
          ],
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: context.brio.inkSecondary,
        ),
      );
}

class _ModelPicker extends ConsumerWidget {
  const _ModelPicker({required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final busy = ref.watch(modelDownloadProvider
        .select((s) => s.isDownloading || s.isVerifying));
    final selected = settings.onDeviceModelId;

    Future<void> select(String id) async {
      if (busy || id == selected) return;
      // 모델을 바꾸면 받아 둔 다른 모델은 쓰지 않으므로 지운다(하나가 0.5~1.6GB).
      if (settings.onDeviceModelPath.isNotEmpty) {
        final ok = await _confirmDelete(context);
        if (ok != true) return;
        await ref.read(modelDownloadProvider.notifier).deleteModel();
      }
      await ref.read(appSettingsProvider.notifier).setOnDeviceModelId(id);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(l.aiModelChoose),
        const SizedBox(height: 4),
        _ModelRow(
          title: AiModelCatalog.light.name,
          subtitle:
              l.aiModelLightDesc(_sizeLabel(AiModelCatalog.light.sizeBytes)),
          selected: selected == AiModelCatalog.light.id,
          enabled: !busy,
          onTap: () => select(AiModelCatalog.light.id),
        ),
        _ModelRow(
          title: AiModelCatalog.accurate.name,
          subtitle: l.aiModelAccurateDesc(
              _sizeLabel(AiModelCatalog.accurate.sizeBytes)),
          selected: selected == AiModelCatalog.accurate.id,
          enabled: !busy,
          onTap: () => select(AiModelCatalog.accurate.id),
        ),
        _ModelRow(
          title: l.aiModelCustom,
          subtitle: l.aiModelCustomDesc,
          selected: selected == AiModelCatalog.customId,
          enabled: !busy,
          onTap: () => select(AiModelCatalog.customId),
        ),
        if (selected == AiModelCatalog.customId &&
            settings.onDeviceModelPath.isEmpty) ...[
          const SizedBox(height: 8),
          TextFormField(
            initialValue: settings.onDeviceModelUrl,
            enabled: !busy,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l.modelDownloadUrl,
              hintText: l.modelDownloadUrlHint,
              isDense: true,
            ),
            style: const TextStyle(fontSize: 13),
            onChanged: (v) => ref
                .read(appSettingsProvider.notifier)
                .setOnDeviceModelUrl(v.trim()),
          ),
        ],
      ],
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? t.brand : t.inkMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: t.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: t.inkSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool?> _confirmDelete(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.modelDeleteConfirmTitle),
      content: Text(l.modelDeleteConfirmBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l.modelDeleteButton),
        ),
      ],
    ),
  );
}

String _errorText(AppLocalizations l, ModelDownloadState s) {
  switch (s.errorKind) {
    case ModelDownloadError.invalidUrl:
      return l.modelErrInvalidUrl;
    case ModelDownloadError.http:
      return l.modelErrHttp(s.error ?? '');
    case ModelDownloadError.network:
      return l.modelErrNetwork;
    case ModelDownloadError.checksum:
      return l.modelErrChecksum;
    case ModelDownloadError.storage:
      return l.modelErrStorage;
    case null:
      return '';
  }
}

class _ModelStatus extends ConsumerWidget {
  const _ModelStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.brio;
    final l = AppLocalizations.of(context)!;
    final download = ref.watch(modelDownloadProvider);
    final downloaded = ref.watch(
        appSettingsProvider.select((s) => s.onDeviceModelPath.isNotEmpty));
    final target = ref.watch(modelDownloadTargetProvider);
    final notifier = ref.read(modelDownloadProvider.notifier);

    final String statusText;
    final Color statusColor;
    if (download.isVerifying) {
      statusText = l.modelStatusVerifying;
      statusColor = t.inkSecondary;
    } else if (download.isDownloading) {
      statusText = l.modelStatusDownloading(
        (download.progress * 100).toStringAsFixed(1),
        (download.downloadSpeedBytesPerSec / (1024 * 1024)).toStringAsFixed(1),
      );
      statusColor = t.inkPrimary;
    } else if (downloaded) {
      statusText = l.modelStatusReady;
      statusColor = t.success;
    } else {
      statusText = l.modelStatusNotDownloaded;
      statusColor = t.inkMuted;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Label(l.modelStatus),
            Text(
              statusText,
              style: BrioNumStyle.of(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: statusColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (download.isDownloading || download.isVerifying) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              // 파일 확인 중에는 끝을 알 수 없는 진행 표시로 둔다.
              value: download.isVerifying ? null : download.progress,
              minHeight: 4,
              backgroundColor: t.surfaceSubtle,
              color: t.brand,
            ),
          ),
          const SizedBox(height: 10),
          if (download.isDownloading)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: notifier.cancelDownload,
                child: Text(l.modelDownloadCancelButton),
              ),
            ),
        ] else if (downloaded) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: t.urgent),
              onPressed: () async {
                final ok = await _confirmDelete(context);
                if (ok == true) await notifier.deleteModel();
              },
              child: Text(l.modelDeleteButton),
            ),
          ),
        ] else ...[
          if (download.errorKind != null) ...[
            Text(
              _errorText(l, download),
              style: TextStyle(fontSize: 12.5, color: t.urgent),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton(
            onPressed: notifier.startDownload,
            child: Text(
              target != null && target.sizeBytes > 0
                  ? l.modelDownloadButtonSized(_sizeLabel(target.sizeBytes))
                  : l.modelDownloadButton,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.modelDownloadNote,
            style: TextStyle(fontSize: 12, color: t.inkMuted),
          ),
        ],
      ],
    );
  }
}

/// 받은 모델이 이 기기에서 실제로 도는지 문장 하나로 확인해 보는 곳.
class _InterpretTrial extends ConsumerStatefulWidget {
  const _InterpretTrial();

  @override
  ConsumerState<_InterpretTrial> createState() => _InterpretTrialState();
}

class _InterpretTrialState extends ConsumerState<_InterpretTrial> {
  final _ctrl = TextEditingController();
  bool _running = false;
  ParsedTodoResult? _result;
  LlmException? _error;
  Duration? _took;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final l = AppLocalizations.of(context)!;
    final text = _ctrl.text.trim().isEmpty ? l.aiTestHint : _ctrl.text.trim();
    FocusScope.of(context).unfocus();
    setState(() {
      _running = true;
      _result = null;
      _error = null;
      _took = null;
    });
    final watch = Stopwatch()..start();
    LlmException? error;
    final result = await TodoParser.parseSmart(
      text,
      ref.read(appSettingsProvider),
      runner: ref.read(llmRunnerProvider),
      onModelError: (e) => error = e,
    );
    watch.stop();
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = result;
      _error = error;
      _took = watch.elapsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final l = AppLocalizations.of(context)!;
    final r = _result;
    final e = _error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(l.aiTestTitle),
        const SizedBox(height: 8),
        TextField(
          controller: _ctrl,
          enabled: !_running,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _run(),
          decoration: InputDecoration(hintText: l.aiTestHint, isDense: true),
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _running ? null : _run,
          child: Text(_running ? l.aiTestRunning : l.aiTestRun),
        ),
        if (e != null) ...[
          const SizedBox(height: 10),
          Text(
            e.code == 'UNSUPPORTED_DEVICE'
                ? l.aiErrUnsupported
                : l.aiTestFailed(e.toString()),
            style: TextStyle(fontSize: 12.5, color: t.urgent),
          ),
        ],
        if (r != null) ...[
          const SizedBox(height: 10),
          _ResultLine(l.aiTestTitleLabel, r.cleanedText),
          _ResultLine(l.aiTestDateLabel, r.date == null ? '–' : dateKey(r.date!)),
          _ResultLine(l.aiTestTimeLabel, r.time ?? '–'),
          _ResultLine(l.fieldPriority, r.priority ?? '–'),
          _ResultLine(l.aiTestTagsLabel, r.tags.isEmpty ? '–' : r.tags.join(', ')),
          if (_took != null) ...[
            const SizedBox(height: 4),
            Text(
              l.aiTestTook((_took!.inMilliseconds / 1000).toStringAsFixed(1)),
              style: BrioNumStyle.of(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: t.inkMuted,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _ResultLine extends StatelessWidget {
  const _ResultLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: t.inkSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: BrioNumStyle.of(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: t.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
