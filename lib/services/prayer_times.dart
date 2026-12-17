/// Offline prayer times and qibla direction for the Home page card.
///
/// Uses the standard astronomical method (as in PrayTimes.org) with the
/// parameters JAKIM uses in Malaysia: Subuh at 20° below the horizon, Isyak
/// at 18°, Asar when an object's shadow equals its length plus its noon
/// shadow (Shafi'i), and 2 minutes of ihtiyat (safety margin). Times are
/// estimates; the official e-Solat timetable remains the reference.
library;

import 'dart:math' as math;

class PrayerCity {
  const PrayerCity(this.name, this.lat, this.lng, {this.utcOffset = 8});
  final String name;
  final double lat;
  final double lng;
  final double utcOffset;
}

/// State capitals of Malaysia, for the location picker.
const prayerCities = <PrayerCity>[
  PrayerCity('Kuala Lumpur', 3.1390, 101.6869),
  PrayerCity('Putrajaya', 2.9264, 101.6964),
  PrayerCity('Shah Alam', 3.0733, 101.5185),
  PrayerCity('Kota Bharu', 6.1254, 102.2381),
  PrayerCity('Kuala Terengganu', 5.3302, 103.1408),
  PrayerCity('Kuantan', 3.8077, 103.3260),
  PrayerCity('Johor Bahru', 1.4927, 103.7414),
  PrayerCity('Melaka', 2.1896, 102.2501),
  PrayerCity('Seremban', 2.7258, 101.9424),
  PrayerCity('Ipoh', 4.5975, 101.0901),
  PrayerCity('George Town', 5.4141, 100.3288),
  PrayerCity('Alor Setar', 6.1210, 100.3678),
  PrayerCity('Kangar', 6.4414, 100.1986),
  PrayerCity('Kota Kinabalu', 5.9804, 116.0735),
  PrayerCity('Kuching', 1.5533, 110.3592),
];

PrayerCity prayerCityNamed(String? name) =>
    prayerCities.where((c) => c.name == name).firstOrNull ?? prayerCities.first;

enum Prayer {
  subuh('Subuh'),
  zohor('Zohor'),
  asar('Asar'),
  maghrib('Maghrib'),
  isyak('Isyak');

  const Prayer(this.label);
  final String label;
}

/// The five prayer times on [date] (local wall-clock time of [city]).
Map<Prayer, DateTime> prayerTimesFor(PrayerCity city, DateTime date) {
  final jd = _julian(date.year, date.month, date.day) - city.lng / (15 * 24);
  final lat = city.lat;

  double sunDecl(double t) => _sunPosition(jd + t).decl;
  double eqTime(double t) => _sunPosition(jd + t).eqt;
  double midDay(double t) => _fixHour(12 - eqTime(t));

  double angleTime(double angle, double t, {bool beforeNoon = false}) {
    final decl = sunDecl(t);
    final noon = midDay(t);
    final cosT = (-_sin(angle) - _sin(decl) * _sin(lat)) / (_cos(decl) * _cos(lat));
    final hours = _acos(cosT.clamp(-1.0, 1.0)) / 15;
    return noon + (beforeNoon ? -hours : hours);
  }

  double asrTime(double t) {
    final decl = sunDecl(t);
    final angle = -_acot(1 + _tan((lat - decl).abs()));
    return angleTime(angle, t);
  }

  final raw = <Prayer, double>{
    Prayer.subuh: angleTime(20, 5 / 24, beforeNoon: true),
    Prayer.zohor: midDay(12 / 24),
    Prayer.asar: asrTime(13 / 24),
    Prayer.maghrib: angleTime(0.833, 18 / 24),
    Prayer.isyak: angleTime(18, 18 / 24),
  };

  const ihtiyatMinutes = 2;
  return {
    for (final e in raw.entries)
      e.key: _toDateTime(date, e.value + city.utcOffset - city.lng / 15, ihtiyatMinutes),
  };
}

/// The next prayer after [now], rolling over to tomorrow's Subuh.
(Prayer, DateTime) nextPrayer(PrayerCity city, DateTime now) {
  final today = prayerTimesFor(city, now);
  for (final e in today.entries) {
    if (e.value.isAfter(now)) return (e.key, e.value);
  }
  final tomorrow = prayerTimesFor(city, now.add(const Duration(days: 1)));
  return (Prayer.subuh, tomorrow[Prayer.subuh]!);
}

/// Initial great-circle bearing from the city to the Kaaba, in degrees
/// clockwise from true north.
double qiblaBearing(PrayerCity city) {
  const kaabaLat = 21.422487, kaabaLng = 39.826206;
  final dLng = kaabaLng - city.lng;
  final y = _sin(dLng);
  final x = _cos(city.lat) * _tan(kaabaLat) - _sin(city.lat) * _cos(dLng);
  return (_atan2(y, x) + 360) % 360;
}

/// 16-point compass name for a bearing, e.g. 292 → "WNW".
String compassPoint(double bearing) {
  const points = [
    'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
    'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW',
  ];
  return points[((bearing + 11.25) % 360 ~/ 22.5)];
}

// ---------------------------------------------------------------- helpers ---

DateTime _toDateTime(DateTime date, double hours, int addMinutes) {
  final minutes = (_fixHour(hours) * 60).round() + addMinutes;
  return DateTime(date.year, date.month, date.day).add(Duration(minutes: minutes));
}

double _julian(int year, int month, int day) {
  if (month <= 2) {
    year -= 1;
    month += 12;
  }
  final a = (year / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (year + 4716)).floor() + (30.6001 * (month + 1)).floor() + day + b - 1524.5;
}

({double decl, double eqt}) _sunPosition(double jd) {
  final d = jd - 2451545.0;
  final g = _fixAngle(357.529 + 0.98560028 * d);
  final q = _fixAngle(280.459 + 0.98564736 * d);
  final l = _fixAngle(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g));
  final e = 23.439 - 0.00000036 * d;
  final ra = _atan2(_cos(e) * _sin(l), _cos(l)) / 15;
  return (decl: _asin(_sin(e) * _sin(l)), eqt: q / 15 - _fixHour(ra));
}

const _rad = math.pi / 180;
double _sin(double d) => math.sin(d * _rad);
double _cos(double d) => math.cos(d * _rad);
double _tan(double d) => math.tan(d * _rad);
double _asin(double x) => math.asin(x) / _rad;
double _acos(double x) => math.acos(x) / _rad;
double _atan2(double y, double x) => math.atan2(y, x) / _rad;
double _acot(double x) => math.atan(1 / x) / _rad;
double _fixAngle(double a) => a - 360 * (a / 360).floor();
double _fixHour(double h) => h - 24 * (h / 24).floor();
