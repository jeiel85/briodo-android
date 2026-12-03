import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../providers/app_settings_provider.dart';
import 'ai/ai_model_catalog.dart';
import 'ai/on_device_llm.dart';

/// 모델 다운로드에 쓸 HTTP 클라이언트를 만든다. 테스트에서는 네트워크 없이 동작하는 클라이언트로 교체한다.
final modelDownloadHttpClientProvider =
    Provider<http.Client Function()>((ref) => http.Client.new);

/// 지금 설정에서 받을 모델. 직접 입력한 주소가 올바르지 않으면 null.
final modelDownloadTargetProvider = Provider<AiModel?>((ref) {
  final s = ref.watch(appSettingsProvider
      .select((s) => (s.onDeviceModelId, s.onDeviceModelUrl)));
  if (s.$1 == AiModelCatalog.customId) return AiModelCatalog.custom(s.$2);
  return AiModelCatalog.byId(s.$1) ?? AiModelCatalog.light;
});

/// 다운로드 실패의 종류. 화면이 이 값으로 안내 문구를 고른다.
enum ModelDownloadError {
  /// 주소가 비었거나 .litertlm 파일 주소가 아니다.
  invalidUrl,

  /// 서버가 파일을 주지 않았다 ([ModelDownloadState.error]에 'HTTP 404' 등).
  http,

  /// 받는 도중 연결이 끊겼다. 받은 만큼은 남아 있어 다시 누르면 이어 받는다.
  network,

  /// 다 받았지만 파일이 원본과 다르다(손상). 받은 파일은 지웠다.
  checksum,

  /// 파일을 쓰지 못했다(저장 공간 부족 등).
  storage,
}

class ModelDownloadState {
  final double progress; // 0.0 to 1.0
  final bool isDownloading;

  /// 다 받은 뒤 파일이 온전한지 확인하는 중.
  final bool isVerifying;
  final ModelDownloadError? errorKind;

  /// 오류의 세부 내용(서버 응답 코드, 예외 메시지). 오류가 없으면 null.
  final String? error;
  final int downloadedBytes;
  final int totalBytes;
  final double downloadSpeedBytesPerSec;

  ModelDownloadState({
    this.progress = 0.0,
    this.isDownloading = false,
    this.isVerifying = false,
    this.errorKind,
    this.error,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.downloadSpeedBytesPerSec = 0.0,
  });

  ModelDownloadState copyWith({
    double? progress,
    bool? isDownloading,
    bool? isVerifying,
    ModelDownloadError? errorKind,
    String? error,
    int? downloadedBytes,
    int? totalBytes,
    double? downloadSpeedBytesPerSec,
  }) =>
      ModelDownloadState(
        progress: progress ?? this.progress,
        isDownloading: isDownloading ?? this.isDownloading,
        isVerifying: isVerifying ?? this.isVerifying,
        errorKind: errorKind ?? this.errorKind,
        error: error ?? this.error,
        downloadedBytes: downloadedBytes ?? this.downloadedBytes,
        totalBytes: totalBytes ?? this.totalBytes,
        downloadSpeedBytesPerSec:
            downloadSpeedBytesPerSec ?? this.downloadSpeedBytesPerSec,
      );
}

class _DownloadFailure implements Exception {
  _DownloadFailure(this.kind, this.detail);
  final ModelDownloadError kind;
  final String detail;
}

class ModelDownloadNotifier extends Notifier<ModelDownloadState> {
  http.Client? _client;

  /// 사용자가 취소했는지. 취소로 연결을 끊으면 응답 스트림이 오류로 끝나므로, 그 오류를 실패로 표시하지 않는다.
  bool _cancelRequested = false;

  @override
  ModelDownloadState build() {
    return ModelDownloadState();
  }

  /// 모델 파일을 두는 폴더. 안드로이드 백업에서 빼 둔 경로다(android/app/src/main/res/xml의 백업 규칙).
  static Future<Directory> modelsDir() async {
    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${docDir.path}/models');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// 설정에서 고른 모델을 받는다. 받다 끊긴 파일이 있으면 그 뒤부터 이어 받는다.
  Future<void> startDownload() async {
    if (state.isDownloading || state.isVerifying) return;
    final model = ref.read(modelDownloadTargetProvider);
    if (model == null) {
      state = ModelDownloadState(
          errorKind: ModelDownloadError.invalidUrl, error: '');
      return;
    }

    _cancelRequested = false;
    state = ModelDownloadState(isDownloading: true, totalBytes: model.sizeBytes);
    _client = ref.read(modelDownloadHttpClientProvider)();

    File? part;
    try {
      final dir = await modelsDir();
      final file = File('${dir.path}/${model.fileName}');
      part = File('${file.path}.part');

      var existing = part.existsSync() ? part.lengthSync() : 0;
      final request = http.Request('GET', Uri.parse(model.url));
      if (existing > 0) request.headers['Range'] = 'bytes=$existing-';
      final response = await _client!.send(request);

      if (response.statusCode == 200) {
        // 서버가 이어받기를 받아 주지 않으면 처음부터 다시 받는다.
        existing = 0;
      } else if (response.statusCode != 206) {
        if (response.statusCode == 416) {
          // 남겨 둔 조각이 서버 파일과 맞지 않는다. 지워서 다음 시도는 처음부터 받게 한다.
          _deleteQuietly(part);
        }
        throw _DownloadFailure(
            ModelDownloadError.http, 'HTTP ${response.statusCode}');
      }

      final length = response.contentLength ?? 0;
      final totalBytes =
          length > 0 ? existing + length : model.sizeBytes;
      var downloadedBytes = existing;
      var receivedThisRun = 0;

      final IOSink sink;
      try {
        sink = part.openWrite(
            mode: existing > 0 ? FileMode.append : FileMode.write);
      } on FileSystemException catch (e) {
        throw _DownloadFailure(ModelDownloadError.storage, e.message);
      }
      final stopwatch = Stopwatch()..start();
      var lastEmitMs = -1000;
      try {
        await for (final chunk in response.stream) {
          if (_cancelRequested) break;
          sink.add(chunk);
          downloadedBytes += chunk.length;
          receivedThisRun += chunk.length;

          // 조각마다 화면을 다시 그리지 않도록 초당 10번 정도만 알린다.
          final nowMs = stopwatch.elapsedMilliseconds;
          if (nowMs - lastEmitMs >= 100) {
            lastEmitMs = nowMs;
            final secs = nowMs / 1000.0;
            state = state.copyWith(
              progress: totalBytes > 0 ? downloadedBytes / totalBytes : 0.0,
              downloadedBytes: downloadedBytes,
              totalBytes: totalBytes,
              downloadSpeedBytesPerSec: secs > 0 ? receivedThisRun / secs : 0.0,
            );
          }
        }
      } catch (_) {
        // 받은 만큼은 디스크에 내려 두고(이어받기용) 원래 오류를 그대로 올린다.
        try {
          await sink.close();
        } catch (_) {}
        rethrow;
      }
      try {
        await sink.close();
      } on FileSystemException catch (e) {
        throw _DownloadFailure(ModelDownloadError.storage, e.message);
      }

      if (_cancelRequested) {
        _deleteQuietly(part);
        state = ModelDownloadState();
        return;
      }

      if (model.sizeBytes > 0 && downloadedBytes != model.sizeBytes) {
        // 오류 없이 끝났는데 크기가 모자라면 중간에 끊긴 것이다. 조각은 남겨 이어 받게 한다.
        throw _DownloadFailure(ModelDownloadError.network,
            '$downloadedBytes / ${model.sizeBytes} bytes');
      }

      if (model.sha256.isNotEmpty) {
        state = state.copyWith(
          isDownloading: false,
          isVerifying: true,
          progress: 1.0,
          downloadedBytes: downloadedBytes,
          totalBytes: totalBytes,
        );
        final digest = await sha256.bind(part.openRead()).first;
        if (digest.toString() != model.sha256) {
          _deleteQuietly(part);
          throw _DownloadFailure(ModelDownloadError.checksum, '');
        }
      }

      if (file.existsSync()) file.deleteSync();
      part.renameSync(file.path);
      await _removeOtherModels(dir, keep: file);
      await ref
          .read(appSettingsProvider.notifier)
          .setOnDeviceModelPath(file.path);
      state = ModelDownloadState(
        progress: 1.0,
        downloadedBytes: downloadedBytes,
        totalBytes: totalBytes,
      );
    } on _DownloadFailure catch (e) {
      if (_cancelRequested) {
        if (part != null) _deleteQuietly(part);
        state = ModelDownloadState();
      } else {
        dev.log('Model download failed: ${e.kind} ${e.detail}');
        state = ModelDownloadState(errorKind: e.kind, error: e.detail);
      }
    } catch (e, stackTrace) {
      if (_cancelRequested) {
        dev.log('Model download cancelled ($e)');
        if (part != null) _deleteQuietly(part);
        state = ModelDownloadState();
      } else {
        // 연결 끊김 등. 받은 조각은 남겨 두고 다음에 이어 받는다.
        dev.log('Model download error', error: e, stackTrace: stackTrace);
        state = ModelDownloadState(
          errorKind: e is FileSystemException
              ? ModelDownloadError.storage
              : ModelDownloadError.network,
          error: e.toString(),
        );
      }
    } finally {
      _client?.close();
      _client = null;
    }
  }

  /// 받던 것을 그만두고 받은 조각을 지운다.
  void cancelDownload() {
    if (state.isDownloading) {
      _cancelRequested = true;
      state = state.copyWith(isDownloading: false);
      _client?.close();
      _client = null;
    }
  }

  /// 기기에서 모델을 지운다. 받다 만 조각과 예전 형식의 모델 파일도 함께 지운다.
  Future<void> deleteModel() async {
    await ref.read(llmRunnerProvider).unload();
    final path = ref.read(appSettingsProvider).onDeviceModelPath;
    if (path.isNotEmpty) _deleteQuietly(File(path));
    try {
      await _removeOtherModels(await modelsDir(), keep: null);
    } catch (_) {
      // 폴더를 못 읽어도 설정은 비운다.
    }
    await ref.read(appSettingsProvider.notifier).setOnDeviceModelPath('');
    state = ModelDownloadState();
  }

  /// 저장된 모델 경로가 실제로 쓸 수 있는지 확인하고, 아니면 경로를 비운다.
  ///
  /// 이전 버전이 받은 MediaPipe용 `.bin` 모델은 지금 런타임(LiteRT-LM)에서 못 쓰므로 지우고 다시 받게 한다.
  Future<bool> checkModelExists() async {
    final path = ref.read(appSettingsProvider).onDeviceModelPath;
    if (path.isEmpty) return false;
    final file = File(path);
    final usable = file.existsSync() && path.endsWith('.litertlm');
    if (!usable) {
      _deleteQuietly(file);
      await ref.read(appSettingsProvider.notifier).setOnDeviceModelPath('');
    }
    return usable;
  }

  /// 지금 쓰는 모델([keep]) 말고 폴더에 남은 모델·조각을 지운다. 모델 하나가 0.5~1.6GB라 둘을 같이 두지 않는다.
  Future<void> _removeOtherModels(Directory dir, {required File? keep}) async {
    // 경로 구분자가 플랫폼마다 달라 전체 경로가 아니라 파일 이름으로 견준다.
    final keepName = keep?.uri.pathSegments.last;
    for (final entity in dir.listSync()) {
      if (entity is File && entity.uri.pathSegments.last != keepName) {
        _deleteQuietly(entity);
      }
    }
  }

  void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // 지우지 못해도 다음 다운로드가 같은 이름으로 덮어쓴다.
    }
  }
}

final modelDownloadProvider =
    NotifierProvider<ModelDownloadNotifier, ModelDownloadState>(
  ModelDownloadNotifier.new,
);
