/// 날짜는 앱 전체에서 `YYYY-MM-DD` 문자열(날짜 키)로 주고받는다. 저장 형식과 같고, 문자열 비교가 곧 날짜 비교다.
library;

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

final _keyReg = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$');

/// 날짜 키를 읽는다. 형식이 틀리거나 달력에 없는 날이면 null.
DateTime? tryParseDateKey(String key) {
  final m = _keyReg.firstMatch(key);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final date = DateTime(y, mo, d);
  return date.month == mo && date.day == d ? date : null;
}

DateTime parseDateKey(String key) {
  final now = DateTime.now();
  return tryParseDateKey(key) ?? DateTime(now.year, now.month, now.day);
}

/// 달력 날짜로 더한다. `Duration(days: n)`은 서머타임이 바뀌는 날에 하루가 어긋난다.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

String shiftKey(String key, int days) => dateKey(addDays(parseDateKey(key), days));

/// [to] - [from] 의 날짜 수. 서머타임과 무관하다.
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// 월요일로 시작하는 주의 첫날.
DateTime weekStartOf(DateTime d) => addDays(d, 1 - d.weekday);

/// 'HH:MM' → 자정부터의 분. 비었거나 틀리면 null.
int? minutesOf(String time) {
  final p = time.split(':');
  if (p.length != 2) return null;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return h * 60 + m;
}

String timeOfMinutes(int minutes) {
  final m = minutes.clamp(0, 1439);
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}
