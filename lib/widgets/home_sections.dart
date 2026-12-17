import 'package:flutter/material.dart';

import '../core/services/ai_health_service.dart';
import '../core/services/weather_service.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';

const _ai = AiHealthService();

class HomeTopHeader extends StatelessWidget {
  const HomeTopHeader({super.key, required this.location});

  final UserLocation location;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: c.primary,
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
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: c.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    location.locationName ??
                        (location.isFallback
                            ? 'القاهرة (افتراضي)'
                            : '${location.latitude.toStringAsFixed(2)}, ${location.longitude.toStringAsFixed(2)}'),
                    style: TextStyle(
                      fontSize: 12,
                      color: c.textSecondary,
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
            backgroundColor: c.surface,
            side: BorderSide(color: c.border),
          ),
        ),
      ],
    );
  }
}

class HomeBestTimeCard extends StatelessWidget {
  const HomeBestTimeCard({super.key, required this.bestTime});

  final String bestTime;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.wb_sunny_outlined, color: c.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أفضل وقت للخروج',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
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
              color: c.safeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'الهواء أنضف',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: c.safe,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeHourlyCard extends StatelessWidget {
  const HomeHourlyCard({
    super.key,
    required this.hours,
    required this.conditionType,
    this.lastFeelingLevel,
  });

  final List<AirQualityLog> hours;
  final String conditionType;
  final int? lastFeelingLevel;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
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
                  color: c.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${hours.length} ساعات',
                  style: TextStyle(fontSize: 11, color: c.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < hours.length; i++)
                _buildHourBar(context, hours[i], isNow: i == 0),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHourBar(
    BuildContext context,
    AirQualityLog log, {
    required bool isNow,
  }) {
    final c = context.nafasColors;
    final risk = _ai.riskForReading(
      log,
      conditionType,
      lastFeelingLevel: lastFeelingLevel,
    );
    final color = riskColorFor(risk, brightness: Theme.of(context).brightness);
    final h12 = log.hour % 12 == 0 ? 12 : log.hour % 12;
    final label = isNow ? 'الآن' : '$h12${log.hour < 12 ? 'ص' : 'م'}';

    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isNow ? c.accent : c.textSecondary,
            fontWeight: isNow ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 18,
          height: 44,
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: c.background,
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
}

class HomeAdviceCard extends StatelessWidget {
  const HomeAdviceCard({super.key, required this.advice});

  final String advice;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.auto_awesome, color: c.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'توصية النهاردة',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.accent,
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
}

class HomeMiniMetricsRow extends StatelessWidget {
  const HomeMiniMetricsRow({
    super.key,
    required this.result,
    required this.conditionType,
    this.lastFeelingLevel,
  });

  final AirQualityResult result;
  final String conditionType;
  final int? lastFeelingLevel;

  @override
  Widget build(BuildContext context) {
    final nc = context.nafasColors;
    final brightness = Theme.of(context).brightness;
    final cur = result.current;
    final aqiColor = riskColorFor(
      _ai.riskForAqi(
        cur.aqi,
        conditionType,
        lastFeelingLevel: lastFeelingLevel,
      ),
      brightness: brightness,
    );
    final pm25Color = riskColorFor(
      _ai.riskForPm25(
        cur.pm25,
        conditionType,
        lastFeelingLevel: lastFeelingLevel,
      ),
      brightness: brightness,
    );
    final no2Color = riskColorFor(
      _ai.riskForNo2(
        cur.no2,
        conditionType,
        lastFeelingLevel: lastFeelingLevel,
      ),
      brightness: brightness,
    );

    return Row(
      children: [
        Expanded(child: _miniMetricCard(context, 'AQI', '${cur.aqi}', aqiColor)),
        const SizedBox(width: 8),
        Expanded(
          child: _miniMetricCard(
            context,
            'PM2.5',
            cur.pm25.toStringAsFixed(0),
            pm25Color,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _miniMetricCard(
            context,
            'NO₂',
            cur.no2.toStringAsFixed(0),
            no2Color,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _miniMetricCard(
            context,
            'رطوبة',
            '${result.extras.humidity}%',
            nc.accent,
          ),
        ),
      ],
    );
  }

  Widget _miniMetricCard(
    BuildContext context,
    String label,
    String value,
    Color valueColor,
  ) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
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
}

class HomeQuickCheckinCard extends StatelessWidget {
  const HomeQuickCheckinCard({super.key, required this.onOpenCheckin});

  final void Function({int? initialFeelingLevel}) onOpenCheckin;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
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
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _moodButton(
                SymptomLog.good,
                Icons.sentiment_satisfied_alt_rounded,
                c.safe,
                c.safeBg,
              ),
              const SizedBox(width: 6),
              _moodButton(
                SymptomLog.moderate,
                Icons.sentiment_neutral_rounded,
                c.caution,
                c.cautionBg,
              ),
              const SizedBox(width: 6),
              _moodButton(
                SymptomLog.bad,
                Icons.sentiment_dissatisfied_rounded,
                c.danger,
                c.dangerBg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => onOpenCheckin(),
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
      onTap: () => onOpenCheckin(initialFeelingLevel: level),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }
}
