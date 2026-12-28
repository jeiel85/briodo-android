import 'dart:developer' as dev;

import '../core/day.dart';
import '../providers/app_settings_provider.dart';
import 'ai/ai_todo_interpreter.dart';
import 'ai/on_device_llm.dart';

enum SpanKind { date, time, priority, tag, recurrence }

/// 원문에서 무엇으로 읽었는지. 입력창이 이 자리를 표시한다.
typedef ParsedSpan = ({int start, int end, SpanKind kind});

class ParsedTodoResult {
  final String originalText;
  final String cleanedText;
  final DateTime? date;
  final String? time; // "HH:mm"
  final List<String> tags;
  final String? priority; // "low", "medium", "high", "urgent"
  final String? recurrence;

  /// '매월 31일'처럼 말한 날(1~31). 이번 달에 그 날이 없어 [date]가 앞당겨져도 원래 날을 잃지 않는다.
  final int? dayOfMonth;
  final List<ParsedSpan> spans;

  /// 기기 내 언어 모델의 해석이 들어간 결과인지.
  final bool byModel;

  ParsedTodoResult({
    required this.originalText,
    required this.cleanedText,
    this.date,
    this.time,
    required this.tags,
    this.priority,
    this.recurrence,
    this.dayOfMonth,
    this.spans = const [],
    this.byModel = false,
  });

  @override
  String toString() =>
      'ParsedTodoResult($originalText → $cleanedText, date: $date, time: $time, '
      'tags: $tags, priority: $priority, recurrence: $recurrence)';
}

/// 할 일 문장에서 날짜·시각·반복·우선순위·태그를 찾는 규칙 해석기. 한국어·영어·일본어·중국어를 읽는다.
class TodoParser {
  TodoParser._();

  static const _koTail = r'(?:까지|부터|에는|에)?';

  static final _hashTag = RegExp(r'(?:^|(?<=\s))#([^\s#]+)');

  static final _priorities = <(RegExp, String)>[
    (RegExp(r'!!!|!긴급|!urgent'), 'urgent'),
    (RegExp(r'!!|!높음|!high'), 'high'),
    (RegExp(r'!낮음|!low'), 'low'),
    (RegExp(r'!보통|!medium|(?:^|(?<=\s))!(?=\s|$)|!$'), 'medium'),
  ];

  static final _recurrences = <(RegExp, String)>[
    (RegExp(r'매일(?=\s|$)|매일마다|\bevery ?day\b|\bdaily\b|毎日|每天', caseSensitive: false), 'daily'),
    (RegExp(r'평일마다|평일에?(?=\s|$)|\b(?:every )?weekdays?\b|平日|工作日', caseSensitive: false), 'weekdays'),
    // 뒤에 오는 요일은 날짜로 읽도록 남겨 둔다.
    (RegExp(r'매주|\bevery week\b|\bweekly\b|\bevery(?= (?:mon|tues|wednes|thurs|fri|satur|sun)day)|毎週|每(?=[周週]|星期)', caseSensitive: false), 'weekly'),
    (RegExp(r'매월|매달|\bevery month\b|\bmonthly\b|毎月|每月', caseSensitive: false), 'monthly'),
    (RegExp(r'매년|\bevery year\b|\byearly\b|毎年|每年', caseSensitive: false), 'yearly'),
  ];

  static final _relativeDays = <(RegExp, int)>[
    (RegExp('(?:내일\\s*모레|모레)$_koTail'), 2),
    (RegExp('글피$_koTail'), 3),
    (RegExp('(?:내일|명일)$_koTail'), 1),
    (RegExp('(?:오늘|금일)(?!의)$_koTail'), 0),
    (RegExp(r'\b(?:the )?day after tomorrow\b', caseSensitive: false), 2),
    (RegExp(r'\b(?:by )?(?:tomorrow|tmr)\b', caseSensitive: false), 1),
    (RegExp(r'\b(?:by )?(?:today|tonight)\b', caseSensitive: false), 0),
    (RegExp(r'(?:明後日|あさって)[はにの]?|后天|後天'), 2),
    (RegExp(r'(?:明日|あした)[はにの]?|明天'), 1),
    (RegExp(r'今日[はにの]?|今天'), 0),
  ];

  static final _inDays = RegExp(
      r'(\d{1,3})\s*(일|주)\s*(?:뒤|후)에?(?=\s|$)|\bin (\d{1,3}) (day|week)s?\b|(\d{1,3})\s*(日|天|週間|周)[后後]に?',
      caseSensitive: false);

  static final _inTime = RegExp(
      r'(\d{1,3})\s*(시간|분)\s*(?:뒤|후)에?(?=\s|$)|\bin (\d{1,3}) (hour|minute|min)s?\b|(\d{1,3})\s*(時間|小时|分钟|分)[后後]に?',
      caseSensitive: false);

  static final _koWeekday = RegExp(
      '(이번\\s*주|다음\\s*주|다다음\\s*주)?\\s*([월화수목금토일])요일$_koTail');
  static final _koWeekend =
      RegExp('(이번\\s*주|다음\\s*주|다다음\\s*주)?\\s*주말$_koTail');
  static final _enWeekday = RegExp(
      r'\b(?:(?:on|by) )?(?:(this|next) )?(mon|tues|wednes|thurs|fri|satur|sun)day\b',
      caseSensitive: false);
  static final _jaWeekday =
      RegExp(r'(今週|来週|再来週)?の?([月火水木金土日])曜日?[はにの]?');
  static final _zhWeekday =
      RegExp(r'(?<![一二三四两\d])(下下|下|这|這|本)?(?:周|週|星期|礼拜)([一二三四五六日天])');

  static final _koDate =
      RegExp('(?:(\\d{4})년\\s*)?(\\d{1,2})월\\s*(\\d{1,2})일$_koTail');
  static final _cjkDate = RegExp(r'(?:(\d{4})年)?(\d{1,2})月(\d{1,2})[日号號]に?');
  static final _numericDate = RegExp(
      '(?<![\\d./-])(?:(\\d{4})([./-]))?(\\d{1,2})([./-])(\\d{1,2})(?![\\d./%-]|[a-zA-Z])$_koTail');
  static final _enDate = RegExp(
      r'\b(?:(?:on|by) )?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]* (\d{1,2})(?:st|nd|rd|th)?\b',
      caseSensitive: false);
  static final _monthlyDay = RegExp('(\\d{1,2})[일日号號]$_koTail');

  static final _koClock = RegExp(
      '(\\d{1,2})\\s*시(?!간)\\s*(?:(?:(\\d{1,2})\\s*분)|(반))?$_koTail');
  static final _koPart =
      RegExp(r'(오전|오후|아침|점심|저녁|새벽|낮|밤)(에)?(?=\s|\d|$)');
  static final _digital = RegExp('(?<!\\d)(\\d{1,2})\\s*:\\s*(\\d{2})(?!\\d)$_koTail');
  static final _enClock = RegExp(
      r'\b(?:(?:at|by) )?(\d{1,2})(?::(\d{2}))? ?(am|pm)\b|\bat (\d{1,2})(?::(\d{2}))?\b|\b(?:at )?(noon)\b',
      caseSensitive: false);
  static final _enPart = RegExp(
      r'(?:\bin the |\bthis |(?<=\s{3}))(morning|afternoon|evening)\b',
      caseSensitive: false);
  static final _cjkClock = RegExp(
      r'(午前|午後|朝|夜|上午|下午|早上|晚上|中午)?の?(\d{1,2})(?:時(?!間)|点|點)(?:(半)|(\d{1,2})分)?に?');

  static final _midParticle = RegExp(r'\s+(?:에|에서|을|를|은|는)\s+');
  static final _leadParticle = RegExp(r'^\s*(?:에|에서|을|를|은|는)\s+');
  static final _tailParticle = RegExp(r'\s+(?:에|에서|을|를|은|는)\s*$');
  static final _punctuationOnly = RegExp(r'^[!@#$%^&*(),.?":{}|<>\s]*$');

  /// 낱말이 통째로 들어 있을 때만 태그를 붙인다. 한 글자짜리는 '약속'의 '약'처럼 다른 말에 잘 걸린다.
  static final Map<String, RegExp> _tagWords = {
    '쇼핑': RegExp(r'쇼핑|장보기|사기(?=\s|$)|구매|주문|택배|마트|백화점|쿠팡|다이소|올리브영|결제|장바구니'),
    '업무': RegExp(r'회의|미팅|업무|보고|회사|프로젝트|출근|퇴근|바이어|기획|메일(?=\s|$|을)|계약|세미나|협의'),
    '운동': RegExp(r'헬스|운동|러닝|수영|요가|필라테스|산책|자전거|조깅|피트니스|등산|스쿼트|스트레칭'),
    '약속': RegExp(r'약속|친구|생일|데이트|만남|가족|부모님|식사|생신|외식|모임|동창|파티'),
    '건강': RegExp(r'병원|치과|(?:^|\s)약(?=\s|을|도|$)|진료|검진|영양제|치료|처방|내과|피부과|한의원|비타민|안과'),
    '집안일': RegExp(r'청소|빨래|설거지|분리\s?수거|환기'),
    '학업': RegExp(r'공부|독서|강의|시험|과제|학원|인강|수업|과외|숙제|복습|예습'),
  };

  /// 설정에 따라 문장을 해석한다.
  ///
  /// 규칙 엔진이거나 모델이 기기에 없으면 규칙 결과를, 모델 엔진이면 모델 해석을 규칙 결과에 합친 것을 돌려준다.
  /// 모델이 실패하면(기기 미지원·메모리 부족·형식이 깨진 답 등) 규칙 결과로 대신하고 [onModelError]로 알린다.
  static Future<ParsedTodoResult> parseSmart(
    String text,
    AppSettings settings, {
    required LlmRunner runner,
    DateTime? baseDate,
    void Function(LlmException error)? onModelError,
  }) async {
    if (settings.smartInputEngine != 'ondevice' ||
        settings.onDeviceModelPath.isEmpty) {
      return parse(text, baseDate: baseDate);
    }
    try {
      return await AiTodoInterpreter.interpret(
        text,
        modelPath: settings.onDeviceModelPath,
        runner: runner,
        baseDate: baseDate,
      );
    } on LlmException catch (e, stackTrace) {
      dev.log('On-device model failed, using rule parser',
          error: e, stackTrace: stackTrace);
      onModelError?.call(e);
      return parse(text, baseDate: baseDate);
    }
  }

  /// [ignore]에 담긴 종류는 읽지 않고 제목에 글자 그대로 남긴다(사용자가 인식을 되돌린 경우).
  static ParsedTodoResult parse(
    String text, {
    DateTime? baseDate,
    Set<SpanKind> ignore = const {},
  }) {
    final now = baseDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final spans = <ParsedSpan>[];

    // 읽은 자리는 같은 길이의 빈칸으로 덮는다. 글자 위치가 원문과 어긋나지 않는다.
    var rest = text;
    void take(Match m, SpanKind kind) {
      final raw = text.substring(m.start, m.end);
      final lead = raw.length - raw.trimLeft().length;
      final start = m.start + lead;
      final end = start + raw.trim().length;
      if (end > start) spans.add((start: start, end: end, kind: kind));
      rest = rest.replaceRange(m.start, m.end, ' ' * (m.end - m.start));
    }

    final tags = <String>[];
    for (final m in _hashTag.allMatches(text)) {
      if (!tags.contains(m.group(1)!)) tags.add(m.group(1)!);
      take(m, SpanKind.tag);
    }

    String? priority;
    for (final (pattern, value) in _priorities) {
      if (ignore.contains(SpanKind.priority)) break;
      final m = pattern.firstMatch(rest);
      if (m == null) continue;
      priority = value;
      take(m, SpanKind.priority);
      break;
    }

    String? recurrence;
    for (final (pattern, value) in _recurrences) {
      if (ignore.contains(SpanKind.recurrence)) break;
      final m = pattern.firstMatch(rest);
      if (m == null) continue;
      recurrence = value;
      take(m, SpanKind.recurrence);
      break;
    }

    DateTime? date;
    String? time;

    final soon =
        ignore.contains(SpanKind.time) ? null : _inTime.firstMatch(rest);
    if (soon != null) {
      final n = int.parse(soon.group(1) ?? soon.group(3) ?? soon.group(5)!);
      final unit = (soon.group(2) ?? soon.group(4) ?? soon.group(6)!).toLowerCase();
      final hours = const {'시간', 'hour', '時間', '小时'}.contains(unit);
      final at = now.add(hours ? Duration(hours: n) : Duration(minutes: n));
      date = DateTime(at.year, at.month, at.day);
      time = timeOfMinutes(at.hour * 60 + at.minute);
      take(soon, SpanKind.time);
    }

    int? dayOfMonth;
    if (date == null && !ignore.contains(SpanKind.date)) {
      final found = _findDate(rest, today, recurrence);
      if (found != null) {
        date = found.$1;
        take(found.$2, SpanKind.date);
        if (found.$2.pattern == _monthlyDay) dayOfMonth = int.parse(found.$2.group(1)!);
      }
    }
    if (time == null && !ignore.contains(SpanKind.time)) {
      final found = _findTime(rest);
      if (found != null) {
        time = found.$1;
        for (final m in found.$2) {
          take(m, SpanKind.time);
        }
      }
    }
    if (time == null &&
        !ignore.contains(SpanKind.time) &&
        RegExp(r'\btonight\b', caseSensitive: false).hasMatch(text)) {
      time = '20:00';
    }

    for (final MapEntry(key: tag, value: words) in _tagWords.entries) {
      if (!tags.contains(tag) && words.hasMatch(text)) tags.add(tag);
    }

    var cleaned = rest
        .replaceAll(_midParticle, ' ')
        .replaceFirst(_leadParticle, '')
        .replaceFirst(_tailParticle, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (_punctuationOnly.hasMatch(cleaned)) cleaned = text.trim();

    return ParsedTodoResult(
      originalText: text,
      cleanedText: cleaned,
      date: date,
      time: time,
      tags: tags,
      priority: priority,
      recurrence: recurrence,
      dayOfMonth: dayOfMonth,
      spans: _joined(text, spans),
    );
  }

  /// '오후'와 '3시'처럼 나란히 읽은 같은 종류는 한 자리로 잇는다.
  static List<ParsedSpan> _joined(String text, List<ParsedSpan> spans) {
    final out = <ParsedSpan>[];
    for (final s in spans..sort((a, b) => a.start.compareTo(b.start))) {
      final last = out.lastOrNull;
      if (last != null &&
          last.kind == s.kind &&
          s.kind != SpanKind.tag &&
          text.substring(last.end, s.start).trim().isEmpty) {
        out.last = (start: last.start, end: s.end, kind: s.kind);
      } else {
        out.add(s);
      }
    }
    return out;
  }

  static (DateTime, Match)? _findDate(String s, DateTime today, String? recurrence) {
    for (final (pattern, days) in _relativeDays) {
      final m = pattern.firstMatch(s);
      if (m != null) return (addDays(today, days), m);
    }

    final later = _inDays.firstMatch(s);
    if (later != null) {
      final n = int.parse(later.group(1) ?? later.group(3) ?? later.group(5)!);
      final unit = (later.group(2) ?? later.group(4) ?? later.group(6)!).toLowerCase();
      final weeks = const {'주', 'week', '週間', '周'}.contains(unit);
      return (addDays(today, weeks ? n * 7 : n), later);
    }

    // 주를 말하지 않으면 다가오는 그 요일, '다음 주'면 다음 월요일로 시작하는 주의 그 요일.
    DateTime weekday(int target, int weeks) {
      final diff = target - today.weekday;
      return addDays(today, weeks == 0 && diff < 0 ? diff + 7 : diff + weeks * 7);
    }

    int koWeeks(String? prefix) => switch (prefix?.replaceAll(RegExp(r'\s'), '')) {
          '다음주' => 1,
          '다다음주' => 2,
          _ => 0,
        };

    if (_koWeekday.firstMatch(s) case final m?) {
      return (weekday('월화수목금토일'.indexOf(m.group(2)!) + 1, koWeeks(m.group(1))), m);
    }
    if (_koWeekend.firstMatch(s) case final m?) {
      return (weekday(DateTime.saturday, koWeeks(m.group(1))), m);
    }
    if (_enWeekday.firstMatch(s) case final m?) {
      const names = ['mon', 'tues', 'wednes', 'thurs', 'fri', 'satur', 'sun'];
      return (
        weekday(names.indexOf(m.group(2)!.toLowerCase()) + 1,
            m.group(1)?.toLowerCase() == 'next' ? 1 : 0),
        m,
      );
    }
    if (_jaWeekday.firstMatch(s) case final m?) {
      final weeks = switch (m.group(1)) { '来週' => 1, '再来週' => 2, _ => 0 };
      return (weekday('月火水木金土日'.indexOf(m.group(2)!) + 1, weeks), m);
    }
    if (_zhWeekday.firstMatch(s) case final m?) {
      final weeks = switch (m.group(1)) { '下' => 1, '下下' => 2, _ => 0 };
      final d = m.group(2) == '天' ? 7 : '一二三四五六日'.indexOf(m.group(2)!) + 1;
      return (weekday(d, weeks), m);
    }

    // 해를 말하지 않았는데 이미 지난 날이면 내년으로 본다.
    DateTime? calendar(int? year, int month, int day) {
      final d = DateTime(year ?? today.year, month, day);
      if (d.month != month || d.day != day) return null;
      return year == null && d.isBefore(today)
          ? DateTime(today.year + 1, month, day)
          : d;
    }

    int? number(String? v) => v == null ? null : int.parse(v);

    for (final pattern in [_koDate, _cjkDate]) {
      final m = pattern.firstMatch(s);
      if (m == null) continue;
      final d = calendar(number(m.group(1)), number(m.group(2))!, number(m.group(3))!);
      if (d != null) return (d, m);
    }
    for (final m in _numericDate.allMatches(s)) {
      final (year, month, day) = (m.group(1), m.group(3)!, m.group(5)!);
      // '3.5' 같은 소수를 날짜로 읽지 않는다. 점과 줄표는 두 자리씩 적었을 때만 날짜다.
      if (year == null && m.group(4) != '/' && (month.length < 2 || day.length < 2)) {
        continue;
      }
      final d = calendar(number(year), int.parse(month), int.parse(day));
      if (d != null) return (d, m);
    }
    if (_enDate.firstMatch(s) case final m?) {
      const names = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
      final d = calendar(
          null, names.indexOf(m.group(1)!.toLowerCase()) + 1, int.parse(m.group(2)!));
      if (d != null) return (d, m);
    }
    if (recurrence == 'monthly') {
      final m = _monthlyDay.firstMatch(s);
      final day = m == null ? 0 : int.parse(m.group(1)!);
      if (m != null && day >= 1 && day <= 31) {
        final month = day < today.day ? today.month + 1 : today.month;
        final last = DateTime(today.year, month + 1, 0).day;
        return (DateTime(today.year, month, day > last ? last : day), m);
      }
    }
    return null;
  }

  static (String, List<Match>)? _findTime(String s) {
    String? clock(int hour, int minute) => hour > 23 || minute > 59
        ? null
        : timeOfMinutes(hour * 60 + minute);

    // 오전·오후를 말하지 않은 1~8시는 낮 시간으로 본다.
    int guess(int hour) => hour >= 1 && hour <= 8 ? hour + 12 : hour;

    final part = _koPart.firstMatch(s);
    final ko = _koClock.firstMatch(s) ?? _digital.firstMatch(s);
    if (ko != null) {
      final raw = int.parse(ko.group(1)!);
      final minute = ko.pattern == _koClock && ko.group(3) != null
          ? 30
          : int.parse(ko.group(2) ?? '0');
      final hour = switch (part?.group(1)) {
        '오전' || '새벽' || '아침' => raw == 12 ? 0 : raw,
        '밤' => raw == 12 ? 0 : (raw >= 6 && raw < 12 ? raw + 12 : raw),
        '오후' || '저녁' => raw < 12 ? raw + 12 : raw,
        '점심' || '낮' => raw >= 1 && raw <= 5 ? raw + 12 : raw,
        _ => ko.pattern == _digital && ko.group(1)!.length == 2 ? raw : guess(raw),
      };
      final t = clock(hour, minute);
      if (t != null) return (t, [ko, ?part]);
    }

    for (final m in _enClock.allMatches(s)) {
      final String? t;
      if (m.group(6) != null) {
        t = '12:00';
      } else if (m.group(3) != null) {
        final raw = int.parse(m.group(1)!);
        final pm = m.group(3)!.toLowerCase() == 'pm';
        t = raw > 12 ? null : clock(raw % 12 + (pm ? 12 : 0), int.parse(m.group(2) ?? '0'));
      } else {
        t = clock(guess(int.parse(m.group(4)!)), int.parse(m.group(5) ?? '0'));
      }
      if (t != null) return (t, [m]);
    }

    if (_cjkClock.firstMatch(s) case final m?) {
      final raw = int.parse(m.group(2)!);
      final hour = switch (m.group(1)) {
        '午前' || '朝' || '上午' || '早上' => raw == 12 ? 0 : raw,
        '午後' || '夜' || '下午' || '晚上' => raw < 12 ? raw + 12 : raw,
        '中午' => raw < 11 ? raw + 12 : raw,
        _ => guess(raw),
      };
      final t = clock(hour, m.group(3) != null ? 30 : int.parse(m.group(4) ?? '0'));
      if (t != null) return (t, [m]);
    }

    if (part != null) {
      final word = part.group(1)!;
      final t = const {
        '새벽': '06:00',
        '아침': '09:00',
        '오전': '09:00',
        '점심': '12:00',
        '낮': '12:00',
        '오후': '14:00',
        '저녁': '19:00',
        '밤': '22:00',
      }[word]!;
      // '저녁에 마트'의 '저녁에'는 시간이지만 '저녁 약속'의 '저녁'은 제목의 일부다.
      final onlyTime =
          part.group(2) != null || const {'오전', '오후', '새벽'}.contains(word);
      return (t, onlyTime ? [part] : const []);
    }
    if (_enPart.firstMatch(s) case final m?) {
      final t = const {
        'morning': '09:00',
        'afternoon': '14:00',
        'evening': '19:00',
      }[m.group(1)!.toLowerCase()]!;
      return (t, [m]);
    }
    return null;
  }
}
