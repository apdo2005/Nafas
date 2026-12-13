import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../../models/health_models.dart';
import '../database/database_helper.dart';

class UserLocation {
  final double latitude;
  final double longitude;

  /// true لو بنستخدم إحداثيات القاهرة الافتراضية.
  final bool isFallback;

  const UserLocation(this.latitude, this.longitude, {this.isFallback = false});
}

class AirQualityResult {
  final AirQualityLog current;
  final List<AirQualityLog> next24Hours;
  final UserLocation location;

  const AirQualityResult({
    required this.current,
    required this.next24Hours,
    required this.location,
  });
}

class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);

  @override
  String toString() => 'WeatherException: $message';
}

class WeatherService {
  WeatherService({http.Client? client, DatabaseHelper? db})
    : _client = client ?? http.Client(),
      _db = db ?? DatabaseHelper.instance;

  final http.Client _client;
  final DatabaseHelper _db;

  static const cairo = UserLocation(30.0444, 31.2357, isFallback: true);
  static const _timeout = Duration(seconds: 15);

  // ---------------- Location ----------------

  /// بترجع موقع المستخدم، ولو الـ GPS مقفول أو الصلاحية مرفوضة
  /// أو حصل أي خطأ بترجع القاهرة عشان التطبيق ما يقفش.
  Future<UserLocation> getUserLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return cairo;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return cairo;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, // دقة المدينة كفاية لجودة الهوا
          timeLimit: Duration(seconds: 10),
        ),
      );
      return UserLocation(position.latitude, position.longitude);
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition().catchError(
        (_) => null,
      );
      return last == null ? cairo : UserLocation(last.latitude, last.longitude);
    }
  }

  // ---------------- Air quality ----------------

  /// بتجيب قراءة الساعة الحالية + الـ 24 ساعة الجاية، وبتحفظ الحالية في الداتابيز.
  Future<AirQualityResult> fetchAirQuality({UserLocation? location}) async {
    final loc = location ?? await getUserLocation();

    // forecast_days=2 عشان الـ 24 ساعة الجاية تكون كاملة حتى لو إحنا بالليل
    // (forecast_days=1 بيرجع ساعات النهاردة بس من 00:00 لـ 23:00).
    final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': loc.latitude.toStringAsFixed(4),
      'longitude': loc.longitude.toStringAsFixed(4),
      'hourly': 'pm2_5,nitrogen_dioxide,european_aqi',
      'timezone': 'auto',
      'forecast_days': '2',
    });

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw const WeatherException('السيرفر اتأخر في الرد، جرّب تاني.');
    } catch (_) {
      throw const WeatherException('مفيش اتصال بالإنترنت.');
    }

    if (response.statusCode != 200) {
      throw WeatherException('خطأ من السيرفر (${response.statusCode}).');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final readings = _parseHourly(json);
    if (readings.isEmpty) {
      throw const WeatherException('مفيش قراءات متاحة للمكان ده دلوقتي.');
    }

    // الوقت الحالي بتوقيت المكان نفسه (مش توقيت الموبايل).
    final offset = Duration(
      seconds: (json['utc_offset_seconds'] as num?)?.toInt() ?? 0,
    );
    final localNow = DateTime.now().toUtc().add(offset);
    final nowDate = _formatDate(localNow);

    var startIndex = readings.indexWhere(
      (r) =>
          r.date.compareTo(nowDate) > 0 ||
          (r.date == nowDate && r.hour >= localNow.hour),
    );
    if (startIndex == -1) startIndex = readings.length - 1;

    final current = readings[startIndex];
    final next24 = readings.skip(startIndex + 1).take(24).toList();

    await _saveCurrent(current);

    return AirQualityResult(
      current: current,
      next24Hours: next24,
      location: loc,
    );
  }

  Future<void> _saveCurrent(AirQualityLog log) async {
    if (await _db.hasAirQualityReading(log.date, log.hour)) return;
    await _db.insertAirQuality(log);
  }

  /// بتحوّل مصفوفات hourly لقائمة AirQualityLog، وبتتخطى أي ساعة فيها قيمة null.
  List<AirQualityLog> _parseHourly(Map<String, dynamic> json) {
    final hourly = json['hourly'] as Map<String, dynamic>?;
    if (hourly == null) return [];

    final times = (hourly['time'] as List).cast<String>();
    final pm25 = hourly['pm2_5'] as List;
    final no2 = hourly['nitrogen_dioxide'] as List;
    final aqi = hourly['european_aqi'] as List;

    final result = <AirQualityLog>[];
    for (var i = 0; i < times.length; i++) {
      if (pm25[i] == null || no2[i] == null || aqi[i] == null) continue;

      // الصيغة: "2026-12-13T08:00"
      final time = times[i];
      final aqiValue = (aqi[i] as num).round();
      result.add(
        AirQualityLog(
          date: time.substring(0, 10),
          hour: int.parse(time.substring(11, 13)),
          aqi: aqiValue,
          pm25: (pm25[i] as num).toDouble(),
          no2: (no2[i] as num).toDouble(),
          statusText: statusFor(aqiValue),
        ),
      );
    }
    return result;
  }

  /// تصنيف الـ European AQI الرسمي.
  static String statusFor(int aqi) {
    if (aqi <= 20) return 'ممتاز';
    if (aqi <= 40) return 'كويس';
    if (aqi <= 60) return 'متوسط';  
    if (aqi <= 80) return 'سيئ';
    if (aqi <= 100) return 'سيئ جداً';
    return 'خطير';
  }

  static String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  void dispose() => _client.close();
}
