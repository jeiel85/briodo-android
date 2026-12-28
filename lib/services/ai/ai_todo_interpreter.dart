import 'dart:convert';

import '../todo_parser.dart';
import 'on_device_llm.dart';

/// 기기 안의 언어 모델로 할 일 문장을 해석한다.
///
/// 작은 모델은 날짜 계산과 형식에서 실수가 잦다. 그래서 규칙 파서([TodoParser.parse])의 결과를 뼈대로 두고,
/// 모델의 답은 검증을 통과한 값만 받아 빈 곳을 채운다([merge]). 모델이 실패하면 호출한 쪽이 규칙 결과를 그대로 쓴다.
class AiTodoInterpreter {
  AiTodoInterpreter._();

  /// 모델에게 고르게 하는 태그. 규칙 파서의 자동 태그·편집 화면의 기본 태그와 같은 이름이다.
  static const allowedTags = ['업무', '개인', '운동', '쇼핑', '건강', '약속', '학업', '집안일'];

  static const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _weekdaysKo = ['월', '화', '수', '목', '금', '토', '일'];

  static const system =
      'You turn one short to-do note into JSON. Reply with one JSON object only, no other text.\n'
      'Keys:\n'
      '"title": the task itself in the note\'s own language and words, without the date, time, priority marks or #tags.\n'
      '"date": "YYYY-MM-DD" taken from the calendar in the message, or null when the note names no day.\n'
      '"time": "HH:MM" in 24-hour form, or null when the note names no time.\n'
      '"tags": up to 2 of ["업무","개인","운동","쇼핑","건강","약속","학업","집안일"], or [] when none fits.\n'
      '"priority": "low", "high" or "urgent" only when the note says so, otherwise null.';

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 모델이 날짜를 계산하지 않고 고르기만 하도록, 앞으로 2주의 달력과 예시를 함께 보낸다.
  static String buildPrompt(String text, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final b = StringBuffer('Calendar:\n');
    for (var i = 0; i < 14; i++) {
      final d = DateTime(today.year, today.month, today.day + i);
      b.write('${_iso(d)} ${_weekdaysEn[d.weekday - 1]} ${_weekdaysKo[d.weekday - 1]}');
      if (i == 0) b.write(' (today, 오늘)');
      if (i == 1) b.write(' (tomorrow, 내일)');
      if (i == 2) b.write(' (모레)');
      b.write('\n');
    }
    final tomorrow = _iso(DateTime(today.year, today.month, today.day + 1));
    b
      ..write('\nNote: 내일 아침 9시에 헬스장 가기\n')
      ..write('JSON: {"title":"헬스장 가기","date":"$tomorrow","time":"09:00","tags":["운동"],"priority":null}\n')
      ..write('\nNote: 급해요 분기 보고서 제출\n')
      ..write('JSON: {"title":"분기 보고서 제출","date":null,"time":null,"tags":["업무"],"priority":"urgent"}\n')
      ..write('\nNote: ${text.replaceAll('\n', ' ').trim()}\n')
      ..write('JSON:');
    return b.toString();
  }

  /// 모델의 답에서 JSON 객체를 꺼낸다. 생각 블록·코드 펜스·앞뒤 군말이 붙어 있어도 된다.
  /// JSON 객체가 없거나 깨졌으면 null.
  static Map<String, dynamic>? extractJson(String response) {
    var s = response.replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '');
    final start = s.indexOf('{');
    if (start < 0) return null;
    // 문자열 안의 중괄호는 세지 않으면서 첫 객체가 닫히는 곳을 찾는다.
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = start; i < s.length; i++) {
      final c = s[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (c == r'\') {
          escaped = true;
        } else if (c == '"') {
          inString = false;
        }
        continue;
      }
      if (c == '"') {
        inString = true;
      } else if (c == '{') {
        depth++;
      } else if (c == '}') {
        depth--;
        if (depth == 0) {
          s = s.substring(start, i + 1);
          try {
            final decoded = jsonDecode(s);
            return decoded is Map<String, dynamic> ? decoded : null;
          } on FormatException {
            return null;
          }
        }
      }
    }
    return null;
  }

  static final _isoDateReg = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final _timeReg = RegExp(r'^(\d{1,2}):(\d{2})$');

  static DateTime? _validDate(Object? raw, DateTime now) {
    if (raw is! String) return null;
    final m = _isoDateReg.firstMatch(raw.trim());
    if (m == null) return null;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    final date = DateTime(y, mo, d);
    // 2월 30일처럼 달력에 없는 날은 DateTime이 다른 날로 넘긴다.
    if (date.year != y || date.month != mo || date.day != d) return null;
    // 지어낸 먼 날짜는 버린다: 어제 이전이나 2년 뒤 이후.
    final today = DateTime(now.year, now.month, now.day);
    if (date.isBefore(today.subtract(const Duration(days: 1)))) return null;
    if (date.isAfter(DateTime(today.year + 2, today.month, today.day))) return null;
    return date;
  }

  static String? _validTime(Object? raw) {
    if (raw is! String) return null;
    final m = _timeReg.firstMatch(raw.trim());
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    if (h > 23 || mi > 59) return null;
    return '${h.toString().padLeft(2, '0')}:${mi.toString().padLeft(2, '0')}';
  }

  static String? _validTitle(Object? raw, String original) {
    if (raw is! String) return null;
    final title = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isEmpty) return null;
    // 제목은 원문을 줄인 것이어야 한다. 원문보다 길거나 원문에 없는 낱말이 섞였으면 지어낸 것으로 본다.
    if (title.length > original.trim().length) return null;
    final source = original.replaceAll(RegExp(r'\s+'), '');
    for (final word in title.split(' ')) {
      if (!source.contains(word)) return null;
    }
    return title;
  }

  /// 규칙 파서 결과([rules])에 모델의 답([model])을 합친다.
  ///
  /// - 날짜·시간·우선순위: 규칙이 찾았으면 규칙 값을 쓴다(정해진 표현은 규칙이 정확하다). 못 찾은 것만 모델 값으로 채운다.
  /// - 제목: 모델 값이 원문을 줄인 것이면 모델 값을 쓴다.
  /// - 태그: 규칙 태그에, 허용 목록에 있는 모델 태그를 더한다(최대 3개).
  static ParsedTodoResult merge(
    ParsedTodoResult rules,
    Map<String, dynamic> model,
    DateTime now,
  ) {
    final title = _validTitle(model['title'], rules.originalText);
    final date = rules.date ?? _validDate(model['date'], now);
    final time = rules.time ?? _validTime(model['time']);

    String? priority = rules.priority;
    final rawPriority = model['priority'];
    if (priority == null &&
        rawPriority is String &&
        const ['low', 'high', 'urgent'].contains(rawPriority.trim().toLowerCase())) {
      priority = rawPriority.trim().toLowerCase();
    }

    final tags = <String>[...rules.tags];
    final rawTags = model['tags'];
    if (rawTags is List) {
      for (final t in rawTags) {
        if (tags.length >= 3) break;
        if (t is String && allowedTags.contains(t.trim()) && !tags.contains(t.trim())) {
          tags.add(t.trim());
        }
      }
    }

    return ParsedTodoResult(
      originalText: rules.originalText,
      cleanedText: title ?? rules.cleanedText,
      date: date,
      time: time,
      tags: tags,
      priority: priority,
      recurrence: rules.recurrence,
      dayOfMonth: rules.dayOfMonth,
      spans: rules.spans,
      byModel: true,
    );
  }

  /// [text]를 모델로 해석한다. 모델을 못 쓰거나 답이 JSON이 아니면 [LlmException]을 던진다.
  static Future<ParsedTodoResult> interpret(
    String text, {
    required String modelPath,
    required LlmRunner runner,
    DateTime? baseDate,
  }) async {
    final now = baseDate ?? DateTime.now();
    final rules = TodoParser.parse(text, baseDate: now);
    final response = await runner.generate(
      modelPath: modelPath,
      system: system,
      prompt: buildPrompt(text, now),
    );
    final json = extractJson(response);
    if (json == null) {
      throw LlmException('BAD_RESPONSE', response.trim());
    }
    return merge(rules, json, now);
  }
}
