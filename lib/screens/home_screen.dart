import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/services/ai_health_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/weather_service.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';
import '../widgets/symptom_checkin_sheet.dart';
import 'ai_insights_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final WeatherService _weatherService = WeatherService();
  final AiHealthService _aiService = const AiHealthService();

  AirQualityResult? _airResult;
  DailyHealthAssessment? _assessment;
  String _conditionType = 'asthma';
  int? _lastFeelingLevel;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _weatherService.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile = await DatabaseHelper.instance.getUserProfile();
      _conditionType = profile?.conditionType ?? 'asthma';

      final result = await _weatherService.fetchAirQuality();
      final assessment = _aiService.assess(
        conditionType: _conditionType,
        current: result.current,
        next24Hours: result.next24Hours,
        lastFeelingLevel: _lastFeelingLevel,
      );

      // جدولة تنبيه الخطر في الخلفية من غير ما يعطل عرض الشاشة.
      NotificationService.instance
          .scheduleDangerAlert(result.next24Hours, _conditionType)
          .catchError((_) {});

      if (!mounted) return;
      setState(() {
        _airResult = result;
        _assessment = assessment;
        _loading = false;
      });
    } on WeatherException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'حصل خطأ غير متوقع، جرّب تسحب لتحت وتحدّث البيانات.';
        _loading = false;
      });
    }
  }

  Future<void> openCheckinSheet({int? initialFeelingLevel}) async {
    final feeling = await SymptomCheckinSheet.show(
      context,
      initialFeelingLevel: initialFeelingLevel,
    );
    if (feeling != null) {
      updateFeelingAndReassess(feeling);
    }
  }

  void updateFeelingAndReassess(int feelingLevel) {
    final result = _airResult;
    if (result == null) return;

    final updated = _aiService.assess(
      conditionType: _conditionType,
      current: result.current,
      next24Hours: result.next24Hours,
      lastFeelingLevel: feelingLevel,
    );

    setState(() {
      _lastFeelingLevel = feelingLevel;
      _assessment = updated;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        top: true,
        bottom: false,
        child: RefreshIndicator(
          color: AppTheme.primary,
          onRefresh: _loadData,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_error != null || _airResult == null || _assessment == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          const Icon(
            Icons.cloud_off_rounded,
            size: 64,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            _error ?? 'تعذر تحميل البيانات',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _loadData,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      );
    }

    final result = _airResult!;
    final assessment = _assessment!;
    final hourlyPreview = [result.current, ...result.next24Hours].take(6).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        _buildTopHeader(result.location),
        const SizedBox(height: 16),
        _buildHeroCard(result, assessment),
        const SizedBox(height: 14),
        _buildBestTimeCard(assessment.bestTimeToGoOut),
        const SizedBox(height: 14),
        _buildHourlyCard(hourlyPreview),
        const SizedBox(height: 14),
        _buildAdviceCard(assessment.onePracticalAdvice),
        const SizedBox(height: 14),
        _buildMiniMetricsRow(result),
        const SizedBox(height: 14),
        _buildQuickCheckinCard(),
      ],
    );
  }

  Widget _buildTopHeader(UserLocation location) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppTheme.primary,
          child: const Text(
            'ن',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'أهلاً بك في نَفَس',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    location.isFallback ? 'القاهرة (افتراضي)' : 'موقعك الحالي',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('التنبيهات الاستباقية مفعّلة حسب حالتك الصحية'),
              ),
            );
          },
          icon: const Icon(Icons.notifications_none_rounded),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppTheme.border),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(
    AirQualityResult result,
    DailyHealthAssessment assessment,
  ) {
    final gradient = _riskGradient(assessment.riskLevel);
    final current = result.current;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AiInsightsScreen(
              assessment: assessment,
              airResult: result,
              conditionType: _conditionType,
            ),
          ),
        );
      },
      child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'تقييم الهواء ليك النهاردة',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  assessment.riskLevel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                    width: 6,
                  ),
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${current.aqi}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const Text(
                      'AQI',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الحالة: ${assessment.riskLevel}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      assessment.explanation,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.25), height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _heroMetric('PM2.5', '${current.pm25.toStringAsFixed(0)} µg/m³'),
              _heroMetric('NO₂', '${current.no2.toStringAsFixed(0)} µg/m³'),
              _heroMetric(
                'الحرارة',
                '${result.extras.temperature.toStringAsFixed(0)}°',
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }

  Widget _heroMetric(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildBestTimeCard(String bestTime) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.wb_sunny_outlined,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'أفضل وقت للخروج',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  bestTime,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.safeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'الهواء أنضف',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.safeGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourlyCard(List<AirQualityLog> hours) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'توقعات الساعات الجاية',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${hours.length} ساعات',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < hours.length; i++)
                _buildHourBar(hours[i], isNow: i == 0),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHourBar(AirQualityLog log, {required bool isNow}) {
    final color = _aqiColor(log.aqi);
    final label = isNow ? 'الآن' : _shortHour(log.hour);

    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isNow ? AppTheme.primary : AppTheme.textSecondary,
            fontWeight: isNow ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 18,
          height: 44,
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: AppTheme.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Container(
            width: 18,
            height: (log.aqi / 150 * 44).clamp(16.0, 44.0),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${log.aqi}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildAdviceCard(String advice) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.auto_awesome, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'توصية النهاردة',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  advice,
                  style: const TextStyle(fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetricsRow(AirQualityResult result) {
    final c = result.current;
    return Row(
      children: [
        Expanded(
          child: _miniMetricCard('AQI', '${c.aqi}', _aqiColor(c.aqi)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _miniMetricCard(
            'PM2.5',
            c.pm25.toStringAsFixed(0),
            AppTheme.cautionAmber,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _miniMetricCard(
            'NO₂',
            c.no2.toStringAsFixed(0),
            AppTheme.safeGreen,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _miniMetricCard(
            'رطوبة',
            '${result.extras.humidity}%',
            AppTheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _miniMetricCard(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCheckinCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'عامل إيه النهاردة؟',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'سجّل حالتك في 5 ثواني لتحسين دقة التقييم',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _moodButton(
                SymptomLog.good,
                Icons.sentiment_satisfied_alt_rounded,
                AppTheme.safeGreen,
                AppTheme.safeBg,
              ),
              const SizedBox(width: 6),
              _moodButton(
                SymptomLog.moderate,
                Icons.sentiment_neutral_rounded,
                AppTheme.cautionAmber,
                AppTheme.cautionBg,
              ),
              const SizedBox(width: 6),
              _moodButton(
                SymptomLog.bad,
                Icons.sentiment_dissatisfied_rounded,
                AppTheme.dangerRed,
                AppTheme.dangerBg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => openCheckinSheet(),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('سجل حالتك في 5 ثواني'),
          ),
        ],
      ),
    );
  }

  Widget _moodButton(int level, IconData icon, Color color, Color bg) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => openCheckinSheet(initialFeelingLevel: level),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  List<Color> _riskGradient(String riskLevel) {
    return switch (riskLevel) {
      DailyHealthAssessment.danger => const [
        Color(0xFFB91C1C),
        Color(0xFFDC2626),
      ],
      DailyHealthAssessment.caution => const [
        Color(0xFFD97706),
        Color(0xFFF59E0B),
      ],
      _ => const [Color(0xFF0D7377), Color(0xFF16A34A)],
    };
  }

  Color _aqiColor(int aqi) {
    if (aqi <= 50) return AppTheme.safeGreen;
    if (aqi <= 100) return AppTheme.cautionAmber;
    return AppTheme.dangerRed;
  }

  String _shortHour(int hour) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12${hour < 12 ? 'ص' : 'م'}';
  }
}
