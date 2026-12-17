import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../../models/health_models.dart';
import '../database/database_helper.dart';

class UserLocation {
  final double latitude;
  final double longitude;

  /// true لو بنستخدم إحداثيات القاهرة الافتراضية.
  final bool isFallback;
  final String? locationName;

  const UserLocation(
    this.latitude,
    this.longitude, {
    this.isFallback = false,
    this.locationName,
  });

  UserLocation copyWith({String? locationName}) {
    return UserLocation(
      latitude,
      longitude,
      isFallback: isFallback,
      locationName: locationName ?? this.locationName,
    );
  }
}

class DailyForecast {
  final String date;
  final int avgAqi;
  final String statusText;

  const DailyForecast({
    required this.date,
    required this.avgAqi,
    required this.statusText,
  });
}

class WeatherExtras {
  final double temperature;
  final int humidity;
  final double windSpeed;
  final List<DailyForecast> next5Days;

  const WeatherExtras({
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.next5Days,
  });
}

class AirQualityResult {
  final AirQualityLog current;
  final List<AirQualityLog> next24Hours;
  final UserLocation location;
  final WeatherExtras extras;

  const AirQualityResult({
    required this.current,
    required this.next24Hours,
    required this.location,
    required this.extras,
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

  static const cairo = UserLocation(
    30.0444,
    31.2357,
    isFallback: true,
    locationName: 'القاهرة (افتراضي)',
  );
  static const _timeout = Duration(seconds: 15);

  // ---------------- Location ----------------

  /// بترجع موقع المستخدم، ولو الـ GPS مقفول أو الصلاحية مرفوضة
  /// أو اتأخر أكتر من 6 ثواني بترجع القاهرة عشان التطبيق ما يقفش.
  Future<UserLocation> getUserLocation() async {
    debugPrint('[WeatherService] Checking location...');
    return _resolveLocation().timeout(
      const Duration(seconds: 6),
      onTimeout: () {
        debugPrint('[WeatherService] Location timeout -> fallback to Cairo');
        return cairo;
      },
    );
  }

  Future<UserLocation> _resolveLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        debugPrint('[WeatherService] Location service disabled -> Cairo');
        return cairo;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('[WeatherService] Location permission denied -> Cairo');
        return cairo;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, // دقة المدينة كفاية لجودة الهوا
          timeLimit: Duration(seconds: 5),
        ),
      );
      debugPrint(
        '[WeatherService] Got GPS: ${position.latitude}, ${position.longitude}',
      );
      return UserLocation(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('[WeatherService] GPS error ($e), trying lastKnown...');
      final last = await Geolocator.getLastKnownPosition().catchError(
        (_) => null,
      );
      if (last == null) {
        debugPrint('[WeatherService] No lastKnown -> fallback to Cairo');
        return cairo;
      }
      return UserLocation(last.latitude, last.longitude);
    }
  }

  // ---------------- Air quality ----------------

  /// بتجيب قراءة الساعة الحالية + الـ 24 ساعة الجاية + بيانات الطقس وتوقعات 5 أيام،
  /// وبتحفظ القراءة الحالية في الداتابيز.
  Future<AirQualityResult> fetchAirQuality({UserLocation? location}) async {
    final loc = location ?? await getUserLocation();
    final lat = loc.latitude.toStringAsFixed(4);
    final lon = loc.longitude.toStringAsFixed(4);

    // forecast_days=5 عشان نحسب متوسط الـ AQI لـ 5 أيام قدام مع الحفاظ على next24Hours.
    // بنطلب us_aqi مع european_aqi عشان لو السيرفر رجّع european_aqi = 0 في بعض الساعات.
    final airUri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': lat,
      'longitude': lon,
      'hourly': 'pm2_5,nitrogen_dioxide,european_aqi,us_aqi',
      'timezone': 'auto',
      'forecast_days': '5',
    });

    final weatherUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat,
      'longitude': lon,
      'current': 'temperature_2m,relative_humidity_2m,wind_speed_10m',
      'timezone': 'auto',
    });

    debugPrint('[WeatherService] Air URI: $airUri');
    debugPrint('[WeatherService] Weather URI: $weatherUri');

    final List<http.Response> responses;
    late final String? resolvedName;
    try {
      final results = await Future.wait([
        _client.get(airUri).timeout(_timeout),
        _client.get(weatherUri).timeout(_timeout),
        if (loc.isFallback)
          Future.value(loc.locationName ?? 'القاهرة (افتراضي)')
        else
          fetchLocationName(loc.latitude, loc.longitude),
      ]);
      responses = [
        results[0] as http.Response,
        results[1] as http.Response,
      ];
      resolvedName = results[2] as String;
    } on TimeoutException catch (e) {
      debugPrint('[WeatherService] TimeoutException: $e');
      throw const WeatherException('السيرفر اتأخر في الرد، جرّب تاني.');
    } catch (e, st) {
      debugPrint('[WeatherService] Request failed: $e\n$st');
      throw const WeatherException('مفيش اتصال بالإنترنت.');
    }

    final airResponse = responses[0];
    final weatherResponse = responses[1];

    debugPrint(
      '[WeatherService] Status -> air: ${airResponse.statusCode}, '
      'weather: ${weatherResponse.statusCode}',
    );

    if (airResponse.statusCode != 200) {
      debugPrint('[WeatherService] Air API error body: ${airResponse.body}');
      throw WeatherException('خطأ من السيرفر (${airResponse.statusCode}).');
    }

    final json = jsonDecode(airResponse.body) as Map<String, dynamic>;
    final readings = _parseHourly(json);
    if (readings.isEmpty) {
      debugPrint('[WeatherService] Parsed 0 hourly readings from: ${airResponse.body}');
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

    var current = readings[startIndex];

    // أحياناً Open-Meteo بيرجع 0.0 لـ pm2_5 و no2 في الساعات المتأخرة من اليوم،
    // فبنعوّض من آخر قراءة غير صفرية متاحة لنفس اليوم قبل الساعة الحالية.
    if (current.pm25 == 0 && current.no2 == 0) {
      final latestValid = readings
          .take(startIndex + 1)
          .lastWhere(
            (r) => r.pm25 > 0 || r.no2 > 0,
            orElse: () => current,
          );
      if (latestValid.pm25 > 0 || latestValid.no2 > 0) {
        final effectiveAqi = current.aqi > 0 ? current.aqi : latestValid.aqi;
        current = AirQualityLog(
          date: current.date,
          hour: current.hour,
          aqi: effectiveAqi,
          pm25: latestValid.pm25,
          no2: latestValid.no2,
          statusText: statusFor(effectiveAqi),
        );
      }
    }

    final next24 = readings.skip(startIndex + 1).take(24).toList();
    final extras = _parseWeatherExtras(weatherResponse, readings, nowDate);

    debugPrint(
      '[WeatherService] Current (${current.date} ${current.hour}:00) -> '
      'AQI=${current.aqi}, PM2.5=${current.pm25}, NO2=${current.no2} | '
      'Temp=${extras.temperature}°C, Humidity=${extras.humidity}%, Wind=${extras.windSpeed} km/h',
    );

    await _saveCurrent(current);

    return AirQualityResult(
      current: current,
      next24Hours: next24,
      location: loc.copyWith(locationName: resolvedName),
      extras: extras,
    );
  }

  Future<String> fetchLocationName(double lat, double lon) async {
    try {
      final uri = Uri.parse(
        'https://api.bigdatacloud.net/data/reverse-geocode-client'
        '?latitude=$lat&longitude=$lon&localityLanguage=ar',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final locality = (data['locality'] as String?)?.trim() ?? '';
        final city = (data['city'] as String?)?.trim() ?? '';
        final gov = (data['principalSubdivision'] as String?)?.trim() ?? '';

        if (locality.isNotEmpty && city.isNotEmpty && locality != city) {
          return '$locality، $city';
        }
        if (locality.isNotEmpty) return locality;
        if (city.isNotEmpty) return city;
        if (gov.isNotEmpty) return gov;
      }
    } catch (_) {}
    return 'موقعك الحالي';
  }

  WeatherExtras _parseWeatherExtras(
    http.Response weatherResponse,
    List<AirQualityLog> readings,
    String nowDate,
  ) {
    var temperature = 0.0;
    var humidity = 0;
    var windSpeed = 0.0;

    if (weatherResponse.statusCode == 200) {
      final weatherJson =
          jsonDecode(weatherResponse.body) as Map<String, dynamic>;
      final current = weatherJson['current'] as Map<String, dynamic>?;
      if (current != null) {
        temperature = (current['temperature_2m'] as num?)?.toDouble() ?? 0.0;
        humidity = (current['relative_humidity_2m'] as num?)?.round() ?? 0;
        windSpeed = (current['wind_speed_10m'] as num?)?.toDouble() ?? 0.0;
      }
    }

    final aqiByDate = <String, List<int>>{};
    for (final r in readings) {
      if (r.date.compareTo(nowDate) < 0) continue;
      aqiByDate.putIfAbsent(r.date, () => []).add(r.aqi);
    }

    final next5Days = aqiByDate.entries.take(5).map((entry) {
      final avg =
          (entry.value.reduce((a, b) => a + b) / entry.value.length).round();
      return DailyForecast(
        date: entry.key,
        avgAqi: avg,
        statusText: statusFor(avg),
      );
    }).toList();

    return WeatherExtras(
      temperature: temperature,
      humidity: humidity,
      windSpeed: windSpeed,
      next5Days: next5Days,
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
    final euAqi = hourly['european_aqi'] as List;
    final usAqi = hourly['us_aqi'] as List?;

    final result = <AirQualityLog>[];
    for (var i = 0; i < times.length; i++) {
      if (pm25[i] == null || no2[i] == null || euAqi[i] == null) continue;

      // الصيغة: "2026-12-13T08:00"
      final time = times[i];
      var aqiValue = (euAqi[i] as num).round();
      if (aqiValue == 0 && usAqi != null && usAqi[i] != null) {
        aqiValue = (usAqi[i] as num).round();
      }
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
