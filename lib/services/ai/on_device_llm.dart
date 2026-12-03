import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 기기 안의 언어 모델에게 글을 만들어 달라고 하는 창구. 시험에서는 가짜로 바꾼다.
abstract class LlmRunner {
  /// [modelPath]의 모델로 [system] 지시와 [prompt]에 대한 답을 만든다.
  /// 모델을 올리지 못하거나 생성에 실패하면 [LlmException]을 던진다.
  Future<String> generate({
    required String modelPath,
    required String system,
    required String prompt,
    int maxOutputTokens = 192,
  });

  /// 돌고 있는 생성을 멈춘다.
  Future<void> cancel();

  /// 모델을 메모리에서 내린다(모델 파일을 지우기 전에 부른다).
  Future<void> unload();
}

class LlmException implements Exception {
  LlmException(this.code, this.message);

  /// 'UNSUPPORTED_DEVICE' | 'LOAD_FAILED' | 'GENERATE_FAILED' | 'TIMEOUT' | 'UNAVAILABLE' 등
  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}

/// 안드로이드 네이티브(LiteRT-LM)와 메서드 채널로 이야기하는 구현.
class ChannelLlmRunner implements LlmRunner {
  ChannelLlmRunner({this.timeout = const Duration(seconds: 90)});

  static const _channel = MethodChannel('app.briodo/ondevice_llm');

  /// 첫 호출은 모델을 올리는 시간까지 들어가므로 넉넉히 잡는다.
  final Duration timeout;

  @override
  Future<String> generate({
    required String modelPath,
    required String system,
    required String prompt,
    int maxOutputTokens = 192,
  }) async {
    try {
      final text = await _channel.invokeMethod<String>('generate', {
        'modelPath': modelPath,
        'system': system,
        'prompt': prompt,
        'maxOutputTokens': maxOutputTokens,
      }).timeout(timeout);
      return text ?? '';
    } on TimeoutException {
      unawaited(cancel());
      throw LlmException('TIMEOUT', '${timeout.inSeconds}s');
    } on PlatformException catch (e) {
      throw LlmException(e.code, e.message ?? '');
    } on MissingPluginException {
      // 안드로이드가 아닌 플랫폼에는 런타임이 없다.
      throw LlmException('UNAVAILABLE', 'on-device model runtime is Android only');
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {
      // 멈출 생성이 없거나 런타임이 없는 플랫폼이면 할 일이 없다.
    }
  }

  @override
  Future<void> unload() async {
    try {
      await _channel.invokeMethod<void>('unload');
    } catch (_) {
      // 올라간 모델이 없거나 런타임이 없는 플랫폼이면 할 일이 없다.
    }
  }
}

final llmRunnerProvider = Provider<LlmRunner>((ref) => ChannelLlmRunner());
