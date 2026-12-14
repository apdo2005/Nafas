import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../models/health_models.dart';
import 'ai_health_service.dart';

class NotificationService {
  NotificationService._({AiHealthService? ai})
    : _ai = ai ?? const AiHealthService();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final AiHealthService _ai;

  static const _dangerAlertId = 1001;
  static const _channelId = 'nafas_danger_alerts';
  static const _channelName = 'تنبيهات جودة الهواء';
  static const _channelDescription =
      'تنبيهات استباقية قبل ارتفاع تلوث الهواء لحالتك الصحية';

  bool _initialized = false;

  /// يهيّئ الإشعارات على Android ويطلب صلاحية التنبيهات على Android 13+.
  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  /// يدور على أول ساعة جاية خطر على حالة المستخدم، ويجدول تنبيه قبلها بساعة
  /// (أو يعرضه فوراً لو الساعة الخطرة هي الجاية مباشرة).
  Future<void> scheduleDangerAlert(
    List<AirQualityLog> next24Hours,
    String conditionType,
  ) async {
    await init();
    await _plugin.cancel(id: _dangerAlertId);

    final dangerousIndex = next24Hours.indexWhere(
      (log) => _ai.isDangerous(log, conditionType),
    );
    if (dangerousIndex == -1) return;

    final target = next24Hours[dangerousIndex];
    final dangerTime = _toDateTime(target.date, target.hour);
    final alertTime = dangerTime.subtract(const Duration(hours: 1));
    final now = DateTime.now();

    const title = 'تنبيه من نفس ⚠️';
    final body =
        'الجو هيبقى سيئ على حالتك الساعة ${_formatHour(target.hour)}، '
        'اقفل الشبابيك وخلي علاجك جنبك';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    if (!alertTime.isAfter(now)) {
      await _plugin.show(
        id: _dangerAlertId,
        title: title,
        body: body,
        notificationDetails: details,
      );
      return;
    }

    await _plugin.zonedSchedule(
      id: _dangerAlertId,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(alertTime, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelDangerAlert() async {
    await init();
    await _plugin.cancel(id: _dangerAlertId);
  }

  DateTime _toDateTime(String date, int hour) {
    final parts = date.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
      hour,
    );
  }

  String _formatHour(int hour) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 ? 'ص' : 'م';
    return '${h12.toString().padLeft(2, '0')}:00 $period';
  }
}
