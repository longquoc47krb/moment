import 'dart:math' as math;

/// Vietnamese lunisolar calendar (UTC+7), computed astronomically
/// (new-moon and solar-longitude algorithm by Hồ Ngọc Đức). No lookup tables
/// and no approximations of month lengths: every month start is derived from
/// the true new moon in the Vietnam time zone.
const int vietnamTimeZone = 7;

class LunarDate {
  const LunarDate({
    required this.day,
    required this.month,
    required this.year,
    required this.isLeapMonth,
  });

  final int day;
  final int month;
  final int year;
  final bool isLeapMonth;

  @override
  bool operator ==(Object other) =>
      other is LunarDate &&
      other.day == day &&
      other.month == month &&
      other.year == year &&
      other.isLeapMonth == isLeapMonth;

  @override
  int get hashCode => Object.hash(day, month, year, isLeapMonth);

  @override
  String toString() => '$day/$month${isLeapMonth ? "N" : ""}/$year';
}

abstract final class LunarCalendar {
  // ---- Julian day helpers -------------------------------------------------

  static int _jdFromDate(int dd, int mm, int yy) {
    final a = (14 - mm) ~/ 12;
    final y = yy + 4800 - a;
    final m = mm + 12 * a - 3;
    var jd =
        dd +
        (153 * m + 2) ~/ 5 +
        365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 -
        32045;
    if (jd < 2299161) {
      jd = dd + (153 * m + 2) ~/ 5 + 365 * y + y ~/ 4 - 32083;
    }
    return jd;
  }

  static DateTime _jdToDate(int jd) {
    int b, c;
    if (jd > 2299160) {
      final a = jd + 32044;
      b = (4 * a + 3) ~/ 146097;
      c = a - (b * 146097) ~/ 4;
    } else {
      b = 0;
      c = jd + 32082;
    }
    final d = (4 * c + 3) ~/ 1461;
    final e = c - (1461 * d) ~/ 4;
    final m = (5 * e + 2) ~/ 153;
    final day = e - (153 * m + 2) ~/ 5 + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = b * 100 + d - 4800 + m ~/ 10;
    return DateTime(year, month, day);
  }

  /// Julian day number of a civil date (time of day ignored).
  static int julianDay(DateTime d) => _jdFromDate(d.day, d.month, d.year);

  // ---- Astronomy ----------------------------------------------------------

  static const double _dr = math.pi / 180;
  static const double _synodic = 29.530588853;

  static double _newMoon(int k) {
    final t = k / 1236.85;
    final t2 = t * t;
    final t3 = t2 * t;
    var jd1 =
        2415020.75933 + 29.53058868 * k + 0.0001178 * t2 - 0.000000155 * t3;
    jd1 += 0.00033 * math.sin((166.56 + 132.87 * t - 0.009173 * t2) * _dr);
    final m = 359.2242 + 29.10535608 * k - 0.0000333 * t2 - 0.00000347 * t3;
    final mpr = 306.0253 + 385.81691806 * k + 0.0107306 * t2 + 0.00001236 * t3;
    final f = 21.2964 + 390.67050646 * k - 0.0016528 * t2 - 0.00000239 * t3;
    var c1 =
        (0.1734 - 0.000393 * t) * math.sin(m * _dr) +
        0.0021 * math.sin(2 * _dr * m);
    c1 -= 0.4068 * math.sin(mpr * _dr) - 0.0161 * math.sin(_dr * 2 * mpr);
    c1 -= 0.0004 * math.sin(_dr * 3 * mpr);
    c1 += 0.0104 * math.sin(_dr * 2 * f) - 0.0051 * math.sin(_dr * (m + mpr));
    c1 -=
        0.0074 * math.sin(_dr * (m - mpr)) -
        0.0004 * math.sin(_dr * (2 * f + m));
    c1 -=
        0.0004 * math.sin(_dr * (2 * f - m)) +
        0.0006 * math.sin(_dr * (2 * f + mpr));
    c1 +=
        0.0010 * math.sin(_dr * (2 * f - mpr)) +
        0.0005 * math.sin(_dr * (2 * mpr + m));
    final double deltat;
    if (t < -11) {
      deltat =
          0.001 +
          0.000839 * t +
          0.0002261 * t2 -
          0.00000845 * t3 -
          0.000000081 * t * t3;
    } else {
      deltat = -0.000278 + 0.000265 * t + 0.000262 * t2;
    }
    return jd1 + c1 - deltat;
  }

  /// Sun's ecliptic longitude in radians [0, 2π) at Julian day [jdn].
  static double _sunLongitude(double jdn) {
    final t = (jdn - 2451545.0) / 36525;
    final t2 = t * t;
    final m =
        357.52910 + 35999.05030 * t - 0.0001559 * t2 - 0.00000048 * t * t2;
    final l0 = 280.46645 + 36000.76983 * t + 0.0003032 * t2;
    var dl = (1.914600 - 0.004817 * t - 0.000014 * t2) * math.sin(_dr * m);
    dl +=
        (0.019993 - 0.000101 * t) * math.sin(_dr * 2 * m) +
        0.000290 * math.sin(_dr * 3 * m);
    var l = l0 + dl;
    final omega = 125.04 - 1934.136 * t;
    l = l - 0.00569 - 0.00478 * math.sin(omega * _dr);
    l *= _dr;
    l -= math.pi * 2 * (l / (math.pi * 2)).floor();
    return l;
  }

  static int _sunLongitudeSector(int dayNumber, int tz) =>
      (_sunLongitude(dayNumber - 0.5 - tz / 24) / math.pi * 6).floor();

  static int _newMoonDay(int k, int tz) =>
      (_newMoon(k) + 0.5 + tz / 24).floor();

  static int _lunarMonth11(int yy, int tz) {
    final off = _jdFromDate(31, 12, yy) - 2415021;
    final k = (off / _synodic).floor();
    var nm = _newMoonDay(k, tz);
    if (_sunLongitudeSector(nm, tz) >= 9) nm = _newMoonDay(k - 1, tz);
    return nm;
  }

  static int _leapMonthOffset(int a11, int tz) {
    final k = ((a11 - 2415021.076998695) / _synodic + 0.5).floor();
    var i = 1;
    var arc = _sunLongitudeSector(_newMoonDay(k + i, tz), tz);
    int last;
    do {
      last = arc;
      i++;
      arc = _sunLongitudeSector(_newMoonDay(k + i, tz), tz);
    } while (arc != last && i < 14);
    return i - 1;
  }

  // ---- Conversion ---------------------------------------------------------

  static final Map<int, LunarDate> _cache = {};

  /// Gregorian → Vietnamese lunar date.
  static LunarDate solarToLunar(
    DateTime date, {
    int timeZone = vietnamTimeZone,
  }) {
    final dayNumber = julianDay(date);
    final key = dayNumber * 100 + timeZone;
    final cached = _cache[key];
    if (cached != null) return cached;

    final k = ((dayNumber - 2415021.076998695) / _synodic).floor();
    // True new moons deviate from the mean lunation by up to ~0.6 day, so
    // search backwards until we find the month that really contains the day.
    var monthK = k + 1;
    var monthStart = _newMoonDay(monthK, timeZone);
    while (monthStart > dayNumber) {
      monthK--;
      monthStart = _newMoonDay(monthK, timeZone);
    }
    var a11 = _lunarMonth11(date.year, timeZone);
    var b11 = a11;
    int lunarYear;
    if (a11 >= monthStart) {
      lunarYear = date.year;
      a11 = _lunarMonth11(date.year - 1, timeZone);
    } else {
      lunarYear = date.year + 1;
      b11 = _lunarMonth11(date.year + 1, timeZone);
    }
    final lunarDay = dayNumber - monthStart + 1;
    final diff = ((monthStart - a11) / 29).floor();
    var leap = false;
    var lunarMonth = diff + 11;
    if (b11 - a11 > 365) {
      final leapDiff = _leapMonthOffset(a11, timeZone);
      if (diff >= leapDiff) {
        lunarMonth = diff + 10;
        if (diff == leapDiff) leap = true;
      }
    }
    if (lunarMonth > 12) lunarMonth -= 12;
    if (lunarMonth >= 11 && diff < 4) lunarYear -= 1;

    final result = LunarDate(
      day: lunarDay,
      month: lunarMonth,
      year: lunarYear,
      isLeapMonth: leap,
    );
    if (_cache.length > 5000) _cache.clear();
    return _cache[key] = result;
  }

  /// Vietnamese lunar → Gregorian. Returns null if the lunar date does not
  /// exist (e.g. a leap month that is not leap that year, or day 30 in a
  /// 29-day month).
  static DateTime? lunarToSolar(
    int day,
    int month,
    int year, {
    bool isLeapMonth = false,
    int timeZone = vietnamTimeZone,
  }) {
    if (day < 1 || day > 30 || month < 1 || month > 12) return null;
    int a11, b11;
    if (month < 11) {
      a11 = _lunarMonth11(year - 1, timeZone);
      b11 = _lunarMonth11(year, timeZone);
    } else {
      a11 = _lunarMonth11(year, timeZone);
      b11 = _lunarMonth11(year + 1, timeZone);
    }
    final k = (0.5 + (a11 - 2415021.076998695) / _synodic).floor();
    var off = month - 11;
    if (off < 0) off += 12;
    if (b11 - a11 > 365) {
      final leapOff = _leapMonthOffset(a11, timeZone);
      var leapMonth = leapOff - 2;
      if (leapMonth < 0) leapMonth += 12;
      if (isLeapMonth && month != leapMonth) return null;
      if (isLeapMonth || off >= leapOff) off += 1;
    } else if (isLeapMonth) {
      return null;
    }
    final monthStart = _newMoonDay(k + off, timeZone);
    final result = _jdToDate(monthStart + day - 1);
    // Reject day 30 of a 29-day month (it would roll into the next month).
    final back = solarToLunar(result, timeZone: timeZone);
    if (back.day != day ||
        back.month != month ||
        back.isLeapMonth != isLeapMonth) {
      return null;
    }
    return result;
  }

  /// Number of days (29 or 30) in a lunar month, or null if it does not exist.
  static int? daysInLunarMonth(
    int month,
    int year, {
    bool isLeapMonth = false,
  }) {
    if (lunarToSolar(30, month, year, isLeapMonth: isLeapMonth) != null)
      return 30;
    if (lunarToSolar(29, month, year, isLeapMonth: isLeapMonth) != null)
      return 29;
    return null;
  }

  /// The leap month number of lunar [year], or null if there is none.
  static int? leapMonthOf(int year) {
    for (var m = 1; m <= 12; m++) {
      if (lunarToSolar(1, m, year, isLeapMonth: true) != null) return m;
    }
    return null;
  }

  // ---- Can Chi ------------------------------------------------------------

  static const _can = [
    'Giáp',
    'Ất',
    'Bính',
    'Đinh',
    'Mậu',
    'Kỷ',
    'Canh',
    'Tân',
    'Nhâm',
    'Quý',
  ];
  static const _chi = [
    'Tý',
    'Sửu',
    'Dần',
    'Mão',
    'Thìn',
    'Tỵ',
    'Ngọ',
    'Mùi',
    'Thân',
    'Dậu',
    'Tuất',
    'Hợi',
  ];

  static String yearCanChi(int lunarYear) =>
      '${_can[(lunarYear + 6) % 10]} ${_chi[(lunarYear + 8) % 12]}';

  static String monthCanChi(LunarDate d) =>
      '${_can[(d.year * 12 + d.month + 3) % 10]} ${_chi[(d.month + 1) % 12]}';

  static String dayCanChi(DateTime solar) {
    final jd = julianDay(solar);
    return '${_can[(jd + 9) % 10]} ${_chi[(jd + 1) % 12]}';
  }

  // ---- 24 solar terms (tiết khí) -----------------------------------------

  static const solarTermNames = [
    'Xuân phân',
    'Thanh minh',
    'Cốc vũ',
    'Lập hạ',
    'Tiểu mãn',
    'Mang chủng',
    'Hạ chí',
    'Tiểu thử',
    'Đại thử',
    'Lập thu',
    'Xử thử',
    'Bạch lộ',
    'Thu phân',
    'Hàn lộ',
    'Sương giáng',
    'Lập đông',
    'Tiểu tuyết',
    'Đại tuyết',
    'Đông chí',
    'Tiểu hàn',
    'Đại hàn',
    'Lập xuân',
    'Vũ thủy',
    'Kinh trập',
  ];

  /// Term index at the END of local day [jd]; a term starts on the day whose
  /// end-of-day index differs from the previous day's.
  static int _termIndex(int jd, int tz) =>
      (_sunLongitude(jd + 0.5 - tz / 24) / (math.pi / 12)).floor();

  /// Name of the solar term that begins on [date] (Vietnam time), if any.
  static String? solarTermStartingOn(
    DateTime date, {
    int timeZone = vietnamTimeZone,
  }) {
    final jd = julianDay(date);
    final today = _termIndex(jd, timeZone);
    if (today == _termIndex(jd - 1, timeZone)) return null;
    return solarTermNames[today % 24];
  }

  // ---- Names --------------------------------------------------------------

  static const _weekdays = [
    'Thứ Hai',
    'Thứ Ba',
    'Thứ Tư',
    'Thứ Năm',
    'Thứ Sáu',
    'Thứ Bảy',
    'Chủ Nhật',
  ];

  static String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

  static const _monthNames = [
    'Giêng',
    'Hai',
    'Ba',
    'Tư',
    'Năm',
    'Sáu',
    'Bảy',
    'Tám',
    'Chín',
    'Mười',
    'Một',
    'Chạp',
  ];

  static String lunarMonthName(int month, {bool leap = false}) =>
      'Tháng ${_monthNames[month - 1]}${leap ? ' nhuận' : ''}';
}
