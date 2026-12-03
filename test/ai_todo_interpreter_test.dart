import 'package:briodo/providers/app_settings_provider.dart';
import 'package:briodo/services/ai/ai_model_catalog.dart';
import 'package:briodo/services/ai/ai_todo_interpreter.dart';
import 'package:briodo/services/ai/on_device_llm.dart';
import 'package:briodo/services/todo_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// 정해 둔 답을 돌려주거나 오류를 던지는 가짜 모델.
class FakeRunner implements LlmRunner {
  FakeRunner.reply(this.response) : error = null;
  FakeRunner.fail(this.error) : response = '';

  final String response;
  final LlmException? error;
  final prompts = <String>[];
  final systems = <String>[];
  final paths = <String>[];

  @override
  Future<String> generate({
    required String modelPath,
    required String system,
    required String prompt,
    int maxOutputTokens = 192,
  }) async {
    paths.add(modelPath);
    systems.add(system);
    prompts.add(prompt);
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<void> unload() async {}
}

void main() {
  // 기준일: 2026-05-26 (화요일)
  final now = DateTime(2026, 5, 26, 10, 30);
  const modelSettings = AppSettings(
    smartInputEngine: 'ondevice',
    onDeviceModelPath: '/models/m.litertlm',
  );

  group('buildPrompt', () {
    test('오늘부터 2주의 달력과 요일, 입력 문장을 담는다', () {
      final p = AiTodoInterpreter.buildPrompt('금요일에 회식', now);
      expect(p, contains('2026-05-26 Tue 화 (today, 오늘)'));
      expect(p, contains('2026-05-27 Wed 수 (tomorrow, 내일)'));
      expect(p, contains('2026-05-29 Fri 금\n'));
      expect(p, contains('2026-06-08 Mon 월\n'));
      expect(p, isNot(contains('2026-06-09')));
      expect(p, endsWith('Note: 금요일에 회식\nJSON:'));
    });

    test('예시의 내일 날짜는 기준일 다음 날이고, 달을 넘겨도 맞다', () {
      final p = AiTodoInterpreter.buildPrompt('x', DateTime(2026, 12, 31));
      expect(p, contains('"date":"2027-01-01","time":"09:00"'));
    });

    test('입력의 줄바꿈은 한 줄로 편다', () {
      final p = AiTodoInterpreter.buildPrompt('장보기\n우유', now);
      expect(p, endsWith('Note: 장보기 우유\nJSON:'));
    });
  });

  group('extractJson', () {
    test('순수 JSON', () {
      expect(AiTodoInterpreter.extractJson('{"title":"a"}'), {'title': 'a'});
    });

    test('코드 펜스와 앞뒤 군말이 붙은 답', () {
      final r = AiTodoInterpreter.extractJson(
          'Here you go:\n```json\n{"title":"치과","tags":["건강"]}\n```\nDone.');
      expect(r, {
        'title': '치과',
        'tags': ['건강']
      });
    });

    test('생각 블록 안의 중괄호는 무시한다', () {
      final r = AiTodoInterpreter.extractJson(
          '<think>maybe {"title":"x"}</think>{"title":"y"}');
      expect(r, {'title': 'y'});
    });

    test('문자열 안의 중괄호와 따옴표 이스케이프', () {
      final r = AiTodoInterpreter.extractJson(r'{"title":"a } \" b"} trailing }');
      expect(r, {'title': r'a } " b'});
    });

    test('JSON이 없거나 끝나지 않았거나 객체가 아니면 null', () {
      expect(AiTodoInterpreter.extractJson('모르겠습니다'), isNull);
      expect(AiTodoInterpreter.extractJson('{"title":"a"'), isNull);
      expect(AiTodoInterpreter.extractJson('{title: a}'), isNull);
      expect(AiTodoInterpreter.extractJson('["a"]'), isNull);
    });
  });

  group('merge', () {
    ParsedTodoResult rules(String text) => TodoParser.parse(text, baseDate: now);

    test('규칙이 못 찾은 날짜·시간·우선순위·태그·제목을 모델 값으로 채운다', () {
      final r = AiTodoInterpreter.merge(
        rules('이번 금요일 퇴근하고 엄마 생신 선물 고르기'),
        {
          'title': '엄마 생신 선물 고르기',
          'date': '2026-05-29',
          'time': '19:00',
          'tags': ['개인'],
          'priority': 'high',
        },
        now,
      );
      expect(r.byModel, isTrue);
      expect(r.cleanedText, '엄마 생신 선물 고르기');
      expect(r.date, DateTime(2026, 5, 29));
      expect(r.time, '19:00');
      expect(r.priority, 'high');
      expect(r.tags, containsAll(['개인']));
    });

    test('규칙이 찾은 날짜·시간·우선순위는 모델 값으로 바꾸지 않는다', () {
      final r = AiTodoInterpreter.merge(
        rules('내일 오후 3시 치과 !!'),
        {'title': '치과', 'date': '2026-06-01', 'time': '09:00', 'priority': 'low'},
        now,
      );
      expect(r.date, DateTime(2026, 5, 27));
      expect(r.time, '15:00');
      expect(r.priority, 'high');
      expect(r.cleanedText, '치과');
    });

    test('형식이 틀리거나 달력에 없는 날짜, 너무 먼 날짜는 버린다', () {
      for (final bad in [
        '2026/05/29',
        '2026-02-30',
        '2026-13-01',
        '2020-01-01',
        '2031-01-01',
        '내일',
        20260529,
        null,
      ]) {
        final r = AiTodoInterpreter.merge(
            rules('보고서 쓰기'), {'title': '보고서 쓰기', 'date': bad}, now);
        expect(r.date, isNull, reason: '$bad');
      }
    });

    test('시간은 0~23시·0~59분만 받고 두 자리로 맞춘다', () {
      ParsedTodoResult m(Object? time) =>
          AiTodoInterpreter.merge(rules('보고서 쓰기'), {'time': time}, now);
      expect(m('9:05').time, '09:05');
      expect(m('23:59').time, '23:59');
      expect(m('24:00').time, isNull);
      expect(m('12:60').time, isNull);
      expect(m('3pm').time, isNull);
      expect(m(null).time, isNull);
    });

    test('우선순위는 low·high·urgent만 받는다(medium과 그 밖의 값은 지정 없음)', () {
      ParsedTodoResult m(Object? p) =>
          AiTodoInterpreter.merge(rules('보고서 쓰기'), {'priority': p}, now);
      expect(m('URGENT').priority, 'urgent');
      expect(m('low').priority, 'low');
      expect(m('medium').priority, isNull);
      expect(m('critical').priority, isNull);
      expect(m(3).priority, isNull);
    });

    test('태그는 허용 목록에 있는 것만 더하고 규칙 태그와 합쳐 3개까지', () {
      final r = AiTodoInterpreter.merge(
        rules('헬스 끝나고 장보기 #주말'),
        {
          'tags': ['운동', 'Shopping', '개인', '약속', 7]
        },
        now,
      );
      expect(r.tags, ['주말', '쇼핑', '운동']);
    });

    test('원문에 없는 말이 섞였거나 원문보다 긴 제목은 버리고 규칙 제목을 쓴다', () {
      final base = rules('내일 치과');
      expect(AiTodoInterpreter.merge(base, {'title': '치과 예약하기'}, now).cleanedText,
          base.cleanedText);
      expect(AiTodoInterpreter.merge(base, {'title': 'Dentist'}, now).cleanedText,
          base.cleanedText);
      expect(AiTodoInterpreter.merge(base, {'title': '   '}, now).cleanedText,
          base.cleanedText);
      expect(AiTodoInterpreter.merge(base, {'title': 42}, now).cleanedText,
          base.cleanedText);
    });
  });

  group('TodoParser.parseSmart', () {
    test('규칙 엔진이면 모델을 부르지 않는다', () async {
      final runner = FakeRunner.reply('{"title":"x"}');
      final r = await TodoParser.parseSmart(
        '내일 치과',
        const AppSettings(onDeviceModelPath: '/models/m.litertlm'),
        runner: runner,
        baseDate: now,
      );
      expect(runner.prompts, isEmpty);
      expect(r.byModel, isFalse);
      expect(r.date, DateTime(2026, 5, 27));
    });

    test('모델 엔진이어도 모델 파일이 없으면 규칙 결과를 쓴다', () async {
      final runner = FakeRunner.reply('{"title":"x"}');
      final r = await TodoParser.parseSmart(
        '내일 치과',
        const AppSettings(smartInputEngine: 'ondevice'),
        runner: runner,
        baseDate: now,
      );
      expect(runner.prompts, isEmpty);
      expect(r.byModel, isFalse);
    });

    test('모델 엔진이면 고른 모델 파일로 해석하고 규칙 결과에 합친다', () async {
      final runner = FakeRunner.reply(
          '{"title":"엄마랑 통화","date":null,"time":"19:00","tags":["개인"],"priority":null}');
      final r = await TodoParser.parseSmart(
        '저녁 먹고 7시쯤 엄마랑 통화',
        modelSettings,
        runner: runner,
        baseDate: now,
      );
      expect(runner.paths, ['/models/m.litertlm']);
      expect(runner.systems.single, AiTodoInterpreter.system);
      expect(runner.prompts.single, contains('Note: 저녁 먹고 7시쯤 엄마랑 통화'));
      expect(r.byModel, isTrue);
      expect(r.cleanedText, '엄마랑 통화');
      expect(r.tags, contains('개인'));
    });

    test('모델이 오류를 내면 규칙 결과로 대신하고 오류를 알린다', () async {
      final errors = <LlmException>[];
      final r = await TodoParser.parseSmart(
        '내일 오후 3시 치과',
        modelSettings,
        runner: FakeRunner.fail(LlmException('LOAD_FAILED', 'out of memory')),
        baseDate: now,
        onModelError: errors.add,
      );
      expect(errors.single.code, 'LOAD_FAILED');
      expect(r.byModel, isFalse);
      expect(r.date, DateTime(2026, 5, 27));
      expect(r.time, '15:00');
    });

    test('모델의 답이 JSON이 아니면 규칙 결과로 대신하고 BAD_RESPONSE로 알린다', () async {
      final errors = <LlmException>[];
      final r = await TodoParser.parseSmart(
        '내일 치과',
        modelSettings,
        runner: FakeRunner.reply('죄송하지만 이해하지 못했습니다.'),
        baseDate: now,
        onModelError: errors.add,
      );
      expect(errors.single.code, 'BAD_RESPONSE');
      expect(r.byModel, isFalse);
      expect(r.cleanedText, '치과');
    });
  });

  group('AiModelCatalog', () {
    test('목록의 모델은 고정된 커밋의 https .litertlm 주소와 64자리 해시를 가진다', () {
      for (final m in AiModelCatalog.all) {
        final uri = Uri.parse(m.url);
        expect(uri.scheme, 'https');
        expect(uri.host, 'huggingface.co');
        expect(uri.path, matches(RegExp(r'/resolve/[0-9a-f]{40}/')));
        expect(uri.pathSegments.last, m.fileName);
        expect(m.fileName, endsWith('.litertlm'));
        expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(m.sizeBytes, greaterThan(100 * 1024 * 1024));
        expect(AiModelCatalog.byId(m.id), same(m));
      }
      expect(AiModelCatalog.byId(AiModelCatalog.defaultId), isNotNull);
      expect(AiModelCatalog.byId('nope'), isNull);
    });

    test('직접 입력한 주소는 http(s)의 .litertlm 파일만 받는다', () {
      // 파일 이름의 공백 등은 저장할 때 밑줄로 바꾼다.
      final spaced =
          AiModelCatalog.custom(' https://example.com/a/my model.litertlm ')!;
      expect(spaced.fileName, 'my_model.litertlm');
      final m = AiModelCatalog.custom('https://example.com/a/my-model.litertlm?download=1')!;
      expect(m.fileName, 'my-model.litertlm');
      expect(m.sha256, isEmpty);
      expect(AiModelCatalog.custom(''), isNull);
      expect(AiModelCatalog.custom('ftp://example.com/m.litertlm'), isNull);
      expect(AiModelCatalog.custom('https://example.com/m.bin'), isNull);
      expect(AiModelCatalog.custom('m.litertlm'), isNull);
    });
  });
}
