import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/services/ai_health_service.dart';
import '../core/services/weather_service.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';

const _ai = AiHealthService();

class AirQualityGaugeCard extends StatelessWidget {
  const AirQualityGaugeCard({
    super.key,
    required this.current,
    required this.assessment,
    required this.conditionType,
  });

  final AirQualityLog current;
  final DailyHealthAssessment assessment;
  final String conditionType;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final brightness = Theme.of(context).brightness;
    final color = riskColorFor(assessment.riskLevel, brightness: brightness);
    final pollutant = _ai.mainPollutant(current, conditionType);
    final subtitle = pollutant == 'AQI'
        ? 'مؤشر AQI الأوروبي: ${current.aqi}'
        : 'مؤشر AQI الأوروبي: ${current.aqi} • العامل الأعلى لحالتك: $pollutant';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 9),
              color: color.withValues(alpha: 0.1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${current.aqi}',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: color,
                    height: 1.1,
                  ),
                ),
                Text(
                  'AQI',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              assessment.riskLevel,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class AirQualityPollutantGrid extends StatelessWidget {
  const AirQualityPollutantGrid({
    super.key,
    required this.current,
    required this.extras,
    required this.conditionType,
    this.lastFeelingLevel,
  });

  final AirQualityLog current;
  final WeatherExtras extras;
  final String conditionType;
  final int? lastFeelingLevel;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final brightness = Theme.of(context).brightness;
    final pm25Risk = _ai.riskForPm25(
      current.pm25,
      conditionType,
      lastFeelingLevel: lastFeelingLevel,
    );
    final no2Risk = _ai.riskForNo2(
      current.no2,
      conditionType,
      lastFeelingLevel: lastFeelingLevel,
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _detailTile(
                context,
                title: 'PM2.5',
                value: '${current.pm25.toStringAsFixed(1)} µg/m³',
                badge: pm25Risk,
                badgeColor: riskColorFor(pm25Risk, brightness: brightness),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _detailTile(
                context,
                title: 'NO₂',
                value: '${current.no2.toStringAsFixed(1)} µg/m³',
                badge: no2Risk,
                badgeColor: riskColorFor(no2Risk, brightness: brightness),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _detailTile(
                context,
                title: 'الحرارة',
                value: '${extras.temperature.toStringAsFixed(0)}°C',
                badge: 'الرياح ${extras.windSpeed.toStringAsFixed(0)} كم/س',
                badgeColor: c.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _detailTile(
                context,
                title: 'الرطوبة',
                value: '${extras.humidity}%',
                badge: extras.humidity > 70 ? 'عالية' : 'متوسطة',
                badgeColor: c.accent,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailTile(
    BuildContext context, {
    required String title,
    required String value,
    required String badge,
    required Color badgeColor,
  }) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: c.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                badge,
                style: TextStyle(
                  fontSize: 11,
                  color: badgeColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class AirQualityHourlyChart extends StatelessWidget {
  const AirQualityHourlyChart({
    super.key,
    required this.hourly,
    required this.conditionType,
    this.lastFeelingLevel,
  });

  final List<AirQualityLog> hourly;
  final String conditionType;
  final int? lastFeelingLevel;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final brightness = Theme.of(context).brightness;
    final spots = [
      for (var i = 0; i < hourly.length; i++)
        FlSpot(i.toDouble(), hourly[i].aqi.toDouble()),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'التوقعات بالساعة',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: c.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: TextStyle(fontSize: 10, color: c.textSecondary),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= hourly.length) {
                          return const SizedBox.shrink();
                        }
                        final h = hourly[idx].hour;
                        final h12 = h % 12 == 0 ? 12 : h % 12;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            idx == 0 ? 'الآن' : '$h12${h < 12 ? 'ص' : 'م'}',
                            style: TextStyle(
                              fontSize: 10,
                              color: c.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: c.accent,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final risk = _ai.riskForReading(
                          hourly[index],
                          conditionType,
                          lastFeelingLevel: lastFeelingLevel,
                        );
                        return FlDotCirclePainter(
                          radius: 4.5,
                          color: riskColorFor(risk, brightness: brightness),
                          strokeWidth: 1.5,
                          strokeColor: c.surface,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: c.accent.withValues(alpha: 0.14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AirQualityFiveDaysCard extends StatelessWidget {
  const AirQualityFiveDaysCard({
    super.key,
    required this.days,
    required this.conditionType,
    this.lastFeelingLevel,
  });

  final List<DailyForecast> days;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'الأيام الجاية',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _dayChip(context, days[i], isToday: i == 0)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayChip(
    BuildContext context,
    DailyForecast day, {
    required bool isToday,
  }) {
    final c = context.nafasColors;
    final brightness = Theme.of(context).brightness;
    final risk = _ai.riskForAqi(
      day.avgAqi,
      conditionType,
      lastFeelingLevel: lastFeelingLevel,
    );
    final color = riskColorFor(risk, brightness: brightness);
    final label = isToday ? 'النهاردة' : day.date.substring(5);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            '${day.avgAqi}',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            risk,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class AirQualityMeaningCard extends StatelessWidget {
  const AirQualityMeaningCard({super.key});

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: c.accent),
              const SizedBox(width: 8),
              const Text(
                'إيه معنى الأرقام دي؟',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _MeaningRow(
            term: 'AQI (مؤشر جودة الهواء)',
            desc: 'رقم يجمع حالة الهوا: أقل من 40 ممتاز، ويزيد مع زيادة التلوث.',
          ),
          const SizedBox(height: 8),
          const _MeaningRow(
            term: 'PM2.5 (الجسيمات الدقيقة)',
            desc: 'أتربة ودخان دقيق جداً يدخل الرئة، ويفضل يفضل أقل من 25 µg/m³.',
          ),
          const SizedBox(height: 8),
          const _MeaningRow(
            term: 'NO₂ (ثاني أكسيد النيتروجين)',
            desc: 'غاز ينتج عن عوادم السيارات ويهيّج الشعب الهوائية عند ارتفاعه.',
          ),
        ],
      ),
    );
  }
}

class _MeaningRow extends StatelessWidget {
  const _MeaningRow({required this.term, required this.desc});

  final String term;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          term,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: c.accent,
          ),
        ),
        Text(
          desc,
          style: TextStyle(fontSize: 12, color: c.textSecondary),
        ),
      ],
    );
  }
}
