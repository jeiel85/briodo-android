// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';

import 'package:briodo/providers/app_settings_provider.dart';
import 'package:briodo/providers/todos_provider.dart';
import 'package:briodo/services/model_download_service.dart';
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

  setUp(() {
    docsDir = Directory.systemTemp.createTempSync('briodo_model_test_');
    modelFile = File('${docsDir.path}/gemma-2b-it-cpu-int4.bin');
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

  Future<ProviderContainer> makeContainer(FakeModelServer server) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        modelDownloadHttpClientProvider.overrideWithValue(server.client),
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
    expect(server.requests.single.url.toString(),
        container.read(appSettingsProvider).onDeviceModelUrl);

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
    expect(modelFile.lengthSync(), 10);
    expect(container.read(appSettingsProvider).onDeviceModelPath,
        modelFile.path);
  });

  test('취소하면 받던 파일을 지우고 오류로 표시하지 않는다', () async {
    final server = FakeModelServer(contentLength: 100);
    final container = await makeContainer(server);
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
    expect(modelFile.existsSync(), isFalse);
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
    expect(state.error, contains('HTTP 404'));
    expect(modelFile.existsSync(), isFalse);
    expect(container.read(appSettingsProvider).onDeviceModelPath, isEmpty);
  });

  test('전송 중 연결이 끊기면 오류를 표시하고 받던 파일을 지운다', () async {
    final server = FakeModelServer(contentLength: 100);
    final container = await makeContainer(server);
    final notifier = container.read(modelDownloadProvider.notifier);

    final future = notifier.startDownload();
    await waitUntil(() => server.requests.isNotEmpty);
    server.body.add(List.filled(30, 1));
    await waitUntil(
        () => container.read(modelDownloadProvider).downloadedBytes == 30);
    server.body.addError(http.ClientException('Connection reset'));
    unawaited(server.body.close());
    await future;

    final state = container.read(modelDownloadProvider);
    expect(state.isDownloading, isFalse);
    expect(state.error, contains('Connection reset'));
    expect(modelFile.existsSync(), isFalse);
  });
}
