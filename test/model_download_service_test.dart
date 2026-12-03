// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';

import 'package:briodo/providers/app_settings_provider.dart';
import 'package:briodo/providers/todos_provider.dart';
import 'package:briodo/services/ai/ai_model_catalog.dart';
import 'package:briodo/services/ai/on_device_llm.dart';
import 'package:briodo/services/model_download_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakePathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  FakePathProviderPlatform(this.docsPath);

  final String docsPath;

  @override
  Future<String?> getTemporaryPath() async => docsPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => docsPath;
}

/// 네트워크 없이 응답 스트림을 테스트에서 직접 흘려보내는 가짜 서버.
/// 채널 없이 호출만 기록하는 가짜 모델 실행기.
class FakeLlmRunner implements LlmRunner {
  int unloads = 0;

  @override
  Future<String> generate({
    required String modelPath,
    required String system,
    required String prompt,
    int maxOutputTokens = 192,
  }) async =>
      '';

  @override
  Future<void> cancel() async {}

  @override
  Future<void> unload() async => unloads++;
}

/// 시험용 모델: 1 네 개 뒤에 2 여섯 개, 모두 10바이트.
final testBytes = [...List.filled(4, 1), ...List.filled(6, 2)];
AiModel testModel({String? sha, int sizeBytes = 10}) => AiModel(
      id: 'test',
      name: 'Test',
      fileName: 'test.litertlm',
      url: 'https://example.invalid/test.litertlm',
      sizeBytes: sizeBytes,
      sha256: sha ?? sha256.convert(testBytes).toString(),
      recommendedRamGb: 0,
    );

class FakeModelServer {
  FakeModelServer({this.statusCode = 200, this.contentLength});

  final int statusCode;
  final int? contentLength;
  final body = StreamController<List<int>>();
  final requests = <http.BaseRequest>[];

  http.Client client() => MockClient.streaming((request, _) async {
        requests.add(request);
        return http.StreamedResponse(
          body.stream,
          statusCode,
          contentLength: contentLength,
        );
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docsDir;
  late File modelFile;
  late File partFile;
  final runner = FakeLlmRunner();

  setUp(() {
    docsDir = Directory.systemTemp.createTempSync('briodo_model_test_');
    modelFile = File('${docsDir.path}/models/test.litertlm');
    partFile = File('${modelFile.path}.part');
    PathProviderPlatform.instance = FakePathProviderPlatform(docsDir.path);
  });

  tearDown(() {
    if (docsDir.existsSync()) {
      try {
        docsDir.deleteSync(recursive: true);
      } catch (_) {
        // 윈도우에서 파일 핸들이 늦게 풀리면 임시 폴더 정리가 실패할 수 있다. 시험 결과와 무관하다.
      }
    }
  });

  Future<ProviderContainer> makeContainer(
    FakeModelServer server, {
    AiModel? model,
    Map<String, Object> prefsValues = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        modelDownloadHttpClientProvider.overrideWithValue(server.client),
        modelDownloadTargetProvider.overrideWithValue(model ?? testModel()),
        llmRunnerProvider.overrideWithValue(runner),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// 비동기 파일 입출력이 끝날 때까지 조건을 기다린다.
  Future<void> waitUntil(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('조건이 5초 안에 충족되지 않았습니다.');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('다운로드가 끝나면 진행률 1.0과 모델 경로를 저장한다', () async {
    final server = FakeModelServer(contentLength: 10);
    final container = await makeContainer(server);
    final notifier = container.read(modelDownloadProvider.notifier);

    expect(container.read(modelDownloadProvider).isDownloading, isFalse);

    final future = notifier.startDownload();
    await waitUntil(() => server.requests.isNotEmpty);
    expect(server.requests.single.url.toString(), testModel().url);
    expect(server.requests.single.headers.containsKey('Range'), isFalse);

    server.body.add(List.filled(4, 1));
    await waitUntil(
        () => container.read(modelDownloadProvider).downloadedBytes == 4);
    var state = container.read(modelDownloadProvider);
    expect(state.isDownloading, isTrue);
    expect(state.totalBytes, 10);
    expect(state.progress, closeTo(0.4, 1e-9));

    server.body.add(List.filled(6, 2));
    unawaited(server.body.close());
    await future;

    state = container.read(modelDownloadProvider);
    expect(state.isDownloading, isFalse);
    expect(state.error, isNull);
    expect(state.progress, 1.0);
    expect(modelFile.readAsBytesSync(), testBytes);
    expect(partFile.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath,
        modelFile.path);
  });

  test('취소하면 받던 파일을 지우고 오류로 표시하지 않는다', () async {
    final server = FakeModelServer(contentLength: 100);
    final container =
        await makeContainer(server, model: testModel(sizeBytes: 100));
    final notifier = container.read(modelDownloadProvider.notifier);

    final future = notifier.startDownload();
    await waitUntil(() => server.requests.isNotEmpty);
    server.body.add(List.filled(40, 1));
    await waitUntil(
        () => container.read(modelDownloadProvider).downloadedBytes == 40);

    notifier.cancelDownload();
    expect(container.read(modelDownloadProvider).isDownloading, isFalse);
    // 실제 클라이언트는 close() 하면 받던 응답 스트림이 연결 끊김 오류로 끝난다.
    server.body.addError(http.ClientException('Connection closed'));
    unawaited(server.body.close());
    await future;

    final state = container.read(modelDownloadProvider);
    expect(state.isDownloading, isFalse);
    expect(state.error, isNull);
    expect(state.errorKind, isNull);
    expect(modelFile.existsSync(), isFalse);
    expect(partFile.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });

  test('서버가 200이 아니면 오류를 표시하고 파일을 남기지 않는다', () async {
    final server = FakeModelServer(statusCode: 404);
    final container = await makeContainer(server);
    final notifier = container.read(modelDownloadProvider.notifier);

    final future = notifier.startDownload();
    unawaited(server.body.close());
    await future;

    final state = container.read(modelDownloadProvider);
    expect(state.isDownloading, isFalse);
    expect(state.errorKind, ModelDownloadError.http);
    expect(state.error, contains('HTTP 404'));
    expect(modelFile.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });

  test('전송 중 연결이 끊기면 오류를 표시하고, 다시 받으면 받은 뒤부터 이어 받는다', () async {
    final first = FakeModelServer(contentLength: 10);
    final container = await makeContainer(first);
    final notifier = container.read(modelDownloadProvider.notifier);

    var future = notifier.startDownload();
    await waitUntil(() => first.requests.isNotEmpty);
    first.body.add(List.filled(4, 1));
    await waitUntil(
        () => container.read(modelDownloadProvider).downloadedBytes == 4);
    first.body.addError(http.ClientException('Connection reset'));
    unawaited(first.body.close());
    await future;

    var state = container.read(modelDownloadProvider);
    expect(state.isDownloading, isFalse);
    expect(state.errorKind, ModelDownloadError.network);
    expect(state.error, contains('Connection reset'));
    expect(modelFile.existsSync(), isFalse);
    expect(partFile.lengthSync(), 4);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);

    // 두 번째 시도: 서버는 5번째 바이트부터(206) 남은 6바이트만 보낸다.
    final second = FakeModelServer(statusCode: 206, contentLength: 6);
    final resumed = ProviderContainer(
      overrides: [
        sharedPreferencesProvider
            .overrideWithValue(container.read(sharedPreferencesProvider)),
        modelDownloadHttpClientProvider.overrideWithValue(second.client),
        modelDownloadTargetProvider.overrideWithValue(testModel()),
        llmRunnerProvider.overrideWithValue(runner),
      ],
    );
    addTearDown(resumed.dispose);
    future = resumed.read(modelDownloadProvider.notifier).startDownload();
    await waitUntil(() => second.requests.isNotEmpty);
    expect(second.requests.single.headers['Range'], 'bytes=4-');
    second.body.add(List.filled(6, 2));
    unawaited(second.body.close());
    await future;

    state = resumed.read(modelDownloadProvider);
    expect(state.errorKind, isNull);
    expect(state.progress, 1.0);
    expect(modelFile.readAsBytesSync(), testBytes);
    expect(partFile.existsSync(), isFalse);
    expect(resumed.read(appSettingsProvider).onDeviceModelPath, modelFile.path);
  });

  test('연결이 조용히 끊겨 크기가 모자라면 완료로 치지 않는다', () async {
    final server = FakeModelServer();
    final container = await makeContainer(server);
    final future =
        container.read(modelDownloadProvider.notifier).startDownload();
    await waitUntil(() => server.requests.isNotEmpty);
    server.body.add(List.filled(4, 1));
    unawaited(server.body.close());
    await future;

    final state = container.read(modelDownloadProvider);
    expect(state.errorKind, ModelDownloadError.network);
    expect(modelFile.existsSync(), isFalse);
    expect(partFile.lengthSync(), 4);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });

  test('받은 파일의 해시가 다르면 지우고 손상 오류를 표시한다', () async {
    final server = FakeModelServer(contentLength: 10);
    final container =
        await makeContainer(server, model: testModel(sha: 'a' * 64));
    final future =
        container.read(modelDownloadProvider.notifier).startDownload();
    await waitUntil(() => server.requests.isNotEmpty);
    server.body.add(testBytes);
    unawaited(server.body.close());
    await future;

    final state = container.read(modelDownloadProvider);
    expect(state.isVerifying, isFalse);
    expect(state.errorKind, ModelDownloadError.checksum);
    expect(modelFile.existsSync(), isFalse);
    expect(partFile.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });

  test('주소가 .litertlm 파일이 아니면 요청하지 않고 주소 오류를 표시한다', () async {
    final server = FakeModelServer();
    SharedPreferences.setMockInitialValues({
      'settings.onDeviceModelId': AiModelCatalog.customId,
      'settings.onDeviceModelCustomUrl': 'https://example.invalid/model.bin',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        modelDownloadHttpClientProvider.overrideWithValue(server.client),
      ],
    );
    addTearDown(container.dispose);
    await container.read(modelDownloadProvider.notifier).startDownload();

    expect(container.read(modelDownloadProvider).errorKind,
        ModelDownloadError.invalidUrl);
    expect(server.requests, isEmpty);
    unawaited(server.body.close());
  });

  test('모델을 지우면 메모리에서 내리고 파일·조각·경로를 모두 없앤다', () async {
    modelFile.parent.createSync(recursive: true);
    modelFile.writeAsBytesSync(testBytes);
    final stale = File('${modelFile.parent.path}/other.litertlm.part')
      ..writeAsBytesSync([1, 2, 3]);
    final container = await makeContainer(
      FakeModelServer(),
      prefsValues: {'settings.onDeviceModelPath': modelFile.path},
    );
    final before = runner.unloads;
    await container.read(modelDownloadProvider.notifier).deleteModel();

    expect(runner.unloads, before + 1);
    expect(modelFile.existsSync(), isFalse);
    expect(stale.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });

  test('예전 형식(.bin) 모델은 쓸 수 없으므로 지우고 경로를 비운다', () async {
    final legacy = File('${docsDir.path}/gemma-2b-it-cpu-int4.bin')
      ..writeAsBytesSync([1, 2, 3]);
    final container = await makeContainer(
      FakeModelServer(),
      prefsValues: {'settings.onDeviceModelPath': legacy.path},
    );
    final usable =
        await container.read(modelDownloadProvider.notifier).checkModelExists();

    expect(usable, isFalse);
    expect(legacy.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });
}
