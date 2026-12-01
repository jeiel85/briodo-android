import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter/services.dart';
import '../providers/app_settings_provider.dart';

class ParsedTodoResult {
  final String originalText;
  final String cleanedText;
  final DateTime? date;
  final String? time; // "HH:mm"
  final List<String> tags;
  final String? priority; // "low", "medium", "high", "urgent"

  ParsedTodoResult({
    required this.originalText,
    required this.cleanedText,
    this.date,
    this.time,
    required this.tags,
    this.priority,
  });

  @override
  String toString() {
    return 'ParsedTodoResult(originalText: $originalText, cleanedText: $cleanedText, date: $date, time: $time, tags: $tags, priority: $priority)';
  }
}

class TodoParser {
  static const _channel = MethodChannel('app.briodo/ondevice_llm');

  // 호이스팅된 정적 정규식 — 키 입력마다 재컴파일하지 않음.
  static final _singleExclReg = RegExp(r'\s!$|\s!\s|^!\s');
  static final _singleExclRemoveReg = RegExp(r'\s!$|\s!\s|^!\s|!');
  static final _hashTagReg = RegExp(r'(?:^|\s)#([^\s#]+)');
  static final _relativeDateReg =
      RegExp(r'(내일\s*모레|내일모레|오늘|금일|내일|명일|모레|글피)');
  static final _weekdayReg =
      RegExp(r'(이번주|다음주|다다음주)?\s*([월화수목금토일])요일?(?:에)?');
  static final _weekendReg = RegExp(r'(이번주|다음주|다다음주)?\s*주말(?:에)?');
  static final _specificDateReg =
      RegExp(r'(?:(\d{4})년\s*)?(\d{1,2})월\s*(\d{1,2})일?');
  static final _slashDateReg =
      RegExp(r'(?:(\d{4})[./\-])?(\d{1,2})[./\-](\d{1,2})');
  static final _timeModifierReg = RegExp(r'(오전|오후|아침|점심|저녁|새벽|낮|밤)');
  static final _timeClockReg =
      RegExp(r'(\d{1,2})\s*시\s*(?:(?:(\d{1,2})\s*분)|(반))?');
  static final _digitalTimeReg = RegExp(r'(\d{1,2})\s*:\s*(\d{2})');
  static final _midParticlesReg =
      RegExp(r'\s+에\s+|\s+에서\s+|\s+을\s+|\s+를\s+|\s+은\s+|\s+는\s+');
  static final _leadParticleReg = RegExp(r'^(?:에|에서|을|를|은|는)\s+');
  static final _tailParticleReg = RegExp(r'\s+(?:에|에서|을|를|은|는)$');
  static final _multiSpaceReg = RegExp(r'\s+');
  static final _punctOnlyReg = RegExp(r'^[!@#$%^&*(),.?":{}|<>]*$');
  static final _isoDateReg = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static const Map<String, List<String>> _tagKeywords = {
    '쇼핑': ['쇼핑', '장보기', '사기', '구매', '주문', '택배', '마트', '백화점', '쿠팡', '다이소', '올리브영', '지름', '결제', '장바구니'],
    '업무': ['회의', '미팅', '업무', '보고', '회사', '프로젝트', '출근', '퇴근', '일하기', '바이어', '기획', '이메일', '메일', '계약', '세미나', '협의'],
    '운동': ['헬스', '운동', '러닝', '수영', '요가', '필라테스', '산책', '자전거', '조깅', '피트니스', '짐', '등산', '스쿼트', '스트레칭'],
    '약속': ['약속', '친구', '생일', '데이트', '만남', '가족', '부모님', '식사', '저녁약속', '점심약속', '생신', '외식', '모임', '동창', '파티'],
    '건강': ['병원', '치과', '약', '진료', '검진', '영양제', '치료', '처방', '내과', '피부과', '한의원', '비타민', '안과'],
    '집안일': ['청소', '빨래', '설거지', '정리', '분리수거', '가사', '빨래감', '이불빨래', '먼지털기', '환기', '분리 수거'],
    '학업': ['공부', '독서', '강의', '시험', '과제', '학원', '세미나', '공부하기', '인강', '수업', '과외', '숙제', '복습', '예습', '영어'],
  };

  static Future<ParsedTodoResult> parseSmart(
    String text,
    AppSettings settings, {
    DateTime? baseDate,
  }) async {
    if (settings.smartInputEngine == 'local') {
      return parse(text, baseDate: baseDate);
    }

    if (settings.onDeviceModelPath.isEmpty) {
      dev.log('On-device model path is empty, falling back to local regex');
      return parse(text, baseDate: baseDate);
    }

    final now = baseDate ?? DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    const weekdayNamesEn = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final weekdayStrEn = weekdayNamesEn[now.weekday - 1];

    final systemPromptEn = """Today's date is $todayStr ($weekdayStrEn).
Analyze the user's input task/schedule and convert it into a structured JSON object.
You must return only a valid JSON object matching the format below, without any other text or markdown code block markers.

JSON Format:
{
  "refinedText": "core title of the schedule without date/time/priority details",
  "date": "YYYY-MM-DD format date (calculate relative dates based on today's date $todayStr)",
  "time": "HH:MM format time (null if not specified)",
  "categories": ["tag1", "tag2"],
  "priority": "low, medium, high, urgent (default is medium)"
}

Rules:
1. categories is a list of max 2 tags representing the task category (e.g. Shopping, Work, Exercise, Appointment, Health, Household, Study, etc.).
2. refinedText must be clean and not contain date/time keywords or priority marks.
3. Return ONLY the JSON object starting with { and ending with }.""";

    final gemmaPrompt = """$systemPromptEn

Input: "$text"
Output:
""";

    try {
      dev.log("TodoParser.parseSmart: Starting on-device LLM parsing for text: '$text'");
      await _channel.invokeMethod('initModel', {
        'modelPath': settings.onDeviceModelPath,
      });

      final responseText = await _channel.invokeMethod<String>('generateResponse', {
        'prompt': gemmaPrompt,
      });

      if (responseText != null && responseText.trim().isNotEmpty) {
        String cleanJson = responseText.trim();
        if (cleanJson.contains('```')) {
          final firstIndex = cleanJson.indexOf('{');
          final lastIndex = cleanJson.lastIndexOf('}');
          if (firstIndex != -1 && lastIndex != -1 && lastIndex > firstIndex) {
            cleanJson = cleanJson.substring(firstIndex, lastIndex + 1);
          }
        }

        final parsedMap = jsonDecode(cleanJson) as Map<String, dynamic>;

        final refinedText = parsedMap['refinedText'] as String? ?? text;
        final dateStr = parsedMap['date'] as String?;
        final timeStr = parsedMap['time'] as String?;
        final categories = (parsedMap['categories'] as List?)?.map((e) {
              final s = e.toString().trim().toLowerCase();
              if (s == 'work' || s == 'job') return '업무';
              if (s == 'shopping') return '쇼핑';
              if (s == 'exercise' || s == 'workout') return '운동';
              if (s == 'appointment' || s == 'meeting') return '약속';
              if (s == 'health' || s == 'medical') return '건강';
              if (s == 'household' || s == 'home') return '집안일';
              if (s == 'study' || s == 'school') return '학업';
              return e.toString();
            }).toList() ??
            [];
        final priorityStr = parsedMap['priority'] as String?;

        DateTime? parsedDate;
        if (dateStr != null && _isoDateReg.hasMatch(dateStr)) {
          parsedDate = DateTime.tryParse(dateStr);
        }

        return ParsedTodoResult(
          originalText: text,
          cleanedText: refinedText,
          date: parsedDate,
          time: timeStr,
          tags: categories,
          priority: priorityStr,
        );
      }
    } catch (e, stackTrace) {
      dev.log(
        'On-device LLM Parsing error, falling back to local regex',
        error: e,
        stackTrace: stackTrace,
      );
    }

    return parse(text, baseDate: baseDate);
  }

  /// 자연어 텍스트를 파싱하여 결과를 반환합니다.
  static ParsedTodoResult parse(String text, {DateTime? baseDate}) {
    final original = text;
    final now = baseDate ?? DateTime.now();

    DateTime? parsedDate;
    String? parsedTime;
    String? parsedPriority;
    final parsedTags = <String>[];

    String workingText = text;

    // 0. 명시적 #해시태그 추출
    for (final m in _hashTagReg.allMatches(workingText)) {
      final tag = m.group(1)?.trim();
      if (tag != null && tag.isNotEmpty && !parsedTags.contains(tag)) {
        parsedTags.add(tag);
      }
    }
    workingText = workingText.replaceAll(_hashTagReg, ' ');

    // 1. 우선순위 (Priority) 파싱
    if (workingText.contains('!!!')) {
      parsedPriority = 'urgent';
      workingText = workingText.replaceAll('!!!', '');
    } else if (workingText.contains('!!')) {
      parsedPriority = 'high';
      workingText = workingText.replaceAll('!!', '');
    } else if (workingText.contains('!긴급') || workingText.contains('!urgent')) {
      parsedPriority = 'urgent';
      workingText = workingText.replaceAll('!긴급', '').replaceAll('!urgent', '');
    } else if (workingText.contains('!높음') || workingText.contains('!high')) {
      parsedPriority = 'high';
      workingText = workingText.replaceAll('!높음', '').replaceAll('!high', '');
    } else if (workingText.contains('!낮음') || workingText.contains('!low')) {
      parsedPriority = 'low';
      workingText = workingText.replaceAll('!낮음', '').replaceAll('!low', '');
    } else if (workingText.contains('!보통') || workingText.contains('!medium')) {
      parsedPriority = 'medium';
      workingText = workingText.replaceAll('!보통', '').replaceAll('!medium', '');
    } else {
      if (_singleExclReg.hasMatch(workingText) || workingText.endsWith('!')) {
        parsedPriority = 'medium';
        workingText = workingText.replaceAll(_singleExclRemoveReg, '');
      }
    }

    // 2. 날짜 (Date) 파싱
    final relativeMatch = _relativeDateReg.firstMatch(workingText);
    if (relativeMatch != null) {
      final keyword = relativeMatch.group(1)!;
      if (keyword == '오늘' || keyword == '금일') {
        parsedDate = DateTime(now.year, now.month, now.day);
      } else if (keyword == '내일' || keyword == '명일') {
        final d = now.add(const Duration(days: 1));
        parsedDate = DateTime(d.year, d.month, d.day);
      } else if (keyword == '모레' || keyword == '내일 모레' || keyword == '내일모레') {
        final d = now.add(const Duration(days: 2));
        parsedDate = DateTime(d.year, d.month, d.day);
      } else if (keyword == '글피') {
        final d = now.add(const Duration(days: 3));
        parsedDate = DateTime(d.year, d.month, d.day);
      }
      workingText = workingText.replaceFirst(_relativeDateReg, '');
    }

    if (parsedDate == null) {
      final weekdayMatch = _weekdayReg.firstMatch(workingText);
      if (weekdayMatch != null) {
        final prefix = weekdayMatch.group(1);
        final dayStr = weekdayMatch.group(2)!;

        final targetWeekday = _mapWeekday(dayStr);
        final currentWeekday = now.weekday;
        int daysToAdd = targetWeekday - currentWeekday;

        if (prefix == '다음주') {
          daysToAdd += 7;
        } else if (prefix == '다다음주') {
          daysToAdd += 14;
        } else if (daysToAdd < 0) {
          daysToAdd += 7;
        }

        final d = now.add(Duration(days: daysToAdd));
        parsedDate = DateTime(d.year, d.month, d.day);
        workingText = workingText.replaceFirst(_weekdayReg, '');
      }
    }

    if (parsedDate == null) {
      final weekendMatch = _weekendReg.firstMatch(workingText);
      if (weekendMatch != null) {
        final prefix = weekendMatch.group(1);
        final currentWeekday = now.weekday;
        int daysToAdd = 6 - currentWeekday;
        if (prefix == '다음주') {
          daysToAdd += 7;
        } else if (prefix == '다다음주') {
          daysToAdd += 14;
        } else if (daysToAdd < 0) {
          daysToAdd += 7;
        }
        final d = now.add(Duration(days: daysToAdd));
        parsedDate = DateTime(d.year, d.month, d.day);
        workingText = workingText.replaceFirst(_weekendReg, '');
      }
    }

    if (parsedDate == null) {
      final specificDateMatch = _specificDateReg.firstMatch(workingText);
      if (specificDateMatch != null) {
        final yearStr = specificDateMatch.group(1);
        final month = int.parse(specificDateMatch.group(2)!);
        final day = int.parse(specificDateMatch.group(3)!);
        final year = yearStr != null ? int.parse(yearStr) : now.year;

        if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
          parsedDate = DateTime(year, month, day);
          workingText = workingText.replaceFirst(_specificDateReg, '');
        }
      }
    }

    if (parsedDate == null) {
      final slashDateMatch = _slashDateReg.firstMatch(workingText);
      if (slashDateMatch != null) {
        final yearStr = slashDateMatch.group(1);
        final month = int.parse(slashDateMatch.group(2)!);
        final day = int.parse(slashDateMatch.group(3)!);
        final year = yearStr != null ? int.parse(yearStr) : now.year;

        if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
          parsedDate = DateTime(year, month, day);
          workingText = workingText.replaceFirst(_slashDateReg, '');
        }
      }
    }

    // 3. 시간 (Time) 파싱
    final timeModifierMatch = _timeModifierReg.firstMatch(workingText);
    final modifier = timeModifierMatch?.group(1);

    final timeClockMatch = _timeClockReg.firstMatch(workingText);
    final digitalTimeMatch = _digitalTimeReg.firstMatch(workingText);

    int? hour;
    int? minute;
    bool timeMatched = false;

    if (timeClockMatch != null) {
      timeMatched = true;
      hour = int.tryParse(timeClockMatch.group(1)!);
      final minuteStr = timeClockMatch.group(2);
      final halfStr = timeClockMatch.group(3);
      minute = halfStr == '반'
          ? 30
          : (minuteStr != null ? int.tryParse(minuteStr) : 0);
      workingText = workingText.replaceFirst(_timeClockReg, '');
    } else if (digitalTimeMatch != null) {
      timeMatched = true;
      hour = int.tryParse(digitalTimeMatch.group(1)!);
      minute = int.tryParse(digitalTimeMatch.group(2)!);
      workingText = workingText.replaceFirst(_digitalTimeReg, '');
    }

    if (modifier != null) {
      workingText = workingText.replaceFirst(_timeModifierReg, '');
    }

    if (timeMatched && hour != null && minute != null) {
      if (modifier != null) {
        if (modifier == '오후' ||
            modifier == '저녁' ||
            modifier == '밤' ||
            modifier == '점심') {
          if (hour < 12) {
            hour += 12;
          } else if (hour == 12 && modifier == '밤') {
            hour = 0;
          }
        } else if (modifier == '오전' || modifier == '새벽' || modifier == '아침') {
          if (hour == 12) {
            hour = 0;
          }
        }
      } else if (hour >= 1 && hour <= 8) {
        hour += 12;
      }

      parsedTime =
          '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    } else if (modifier != null) {
      int defHour = 9;
      switch (modifier) {
        case '새벽':
          defHour = 6;
          break;
        case '아침':
        case '오전':
          defHour = 9;
          break;
        case '점심':
        case '낮':
          defHour = 12;
          break;
        case '오후':
          defHour = 14;
          break;
        case '저녁':
          defHour = 19;
          break;
        case '밤':
          defHour = 22;
          break;
      }
      parsedTime = '${defHour.toString().padLeft(2, '0')}:00';
    }

    // 4. 태그 (Tags) 자동 분류
    for (final entry in _tagKeywords.entries) {
      if (parsedTags.contains(entry.key)) continue;
      for (final keyword in entry.value) {
        if (original.contains(keyword)) {
          parsedTags.add(entry.key);
          break;
        }
      }
    }

    // 5. 텍스트 정제 (Clean Text)
    String cleaned = workingText;
    cleaned = cleaned.replaceAll(_midParticlesReg, ' ');
    cleaned = cleaned.replaceFirst(_leadParticleReg, '');
    cleaned = cleaned.replaceFirst(_tailParticleReg, '');
    cleaned = cleaned.replaceAll(_multiSpaceReg, ' ').trim();

    if (cleaned.isEmpty || _punctOnlyReg.hasMatch(cleaned)) {
      cleaned = original.trim();
    }

    return ParsedTodoResult(
      originalText: original,
      cleanedText: cleaned,
      date: parsedDate,
      time: parsedTime,
      tags: parsedTags,
      priority: parsedPriority,
    );
  }

  static int _mapWeekday(String w) {
    switch (w) {
      case '월':
        return 1;
      case '화':
        return 2;
      case '수':
        return 3;
      case '목':
        return 4;
      case '금':
        return 5;
      case '토':
        return 6;
      case '일':
        return 7;
      default:
        return 1;
    }
  }
}
