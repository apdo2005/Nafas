import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/theme/app_theme.dart';

class AnalyticsStatCard extends StatelessWidget {
  const AnalyticsStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.sublabel,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String sublabel;
  final Color valueColor;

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
          Text(
            label,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          Text(
            sublabel,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class AnalyticsCorrelationChart extends StatelessWidget {
  const AnalyticsCorrelationChart({super.key, required this.logs});

  final WeeklyLogs logs;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final days = _last7DaysData();
    final hasAnyData = days.any((d) => d.avgAqi != null || d.feeling != null);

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'الهواء وأعراضك',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Row(
                children: [
                  _legendDot(context, c.accent, 'جودة الهواء'),
                  const SizedBox(width: 10),
                  _legendDot(context, c.danger, 'شدة الأعراض'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!hasAnyData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'مفيش قراءات مسجلة لسه. سجل حالتك أو استخدم البيانات التجريبية من صفحة حسابي.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
              ),
            )
          else
            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 160,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 40,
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
                        interval: 40,
                        reservedSize: 34,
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
                          if (idx < 0 || idx >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              days[idx].shortLabel,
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
                      spots: [
                        for (var i = 0; i < days.length; i++)
                          if (days[i].avgAqi != null)
                            FlSpot(
                              i.toDouble(),
                              days[i].avgAqi!.toDouble().clamp(0, 160),
                            ),
                      ],
                      isCurved: true,
                      color: c.accent,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: c.accent.withValues(alpha: 0.14),
                      ),
                    ),
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < days.length; i++)
                          if (days[i].feeling != null)
                            // بنضرب مستوى الأعراض (1..3) في 45 عشان يظهر بوضوح على نفس المقياس.
                            FlSpot(i.toDouble(), days[i].feeling! * 45.0),
                      ],
                      isCurved: true,
                      color: c.danger,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label) {
    final c = context.nafasColors;
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: c.textSecondary),
        ),
      ],
    );
  }

  List<_DayPoint> _last7DaysData() {
    final aqiByDate = <String, List<int>>{};
    for (final log in logs.airQuality) {
      aqiByDate.putIfAbsent(log.date, () => []).add(log.aqi);
    }
    final feelingByDate = <String, int>{
      for (final s in logs.symptoms) s.date: s.feelingLevel,
    };

    final today = DateTime.now();
    return List.generate(7, (i) {
      final dt = today.subtract(Duration(days: 6 - i));
      final dateStr =
          '${dt.year.toString().padLeft(4, '0')}-'
          '${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')}';
      final aqis = aqiByDate[dateStr];
      final avgAqi = (aqis == null || aqis.isEmpty)
          ? null
          : (aqis.reduce((a, b) => a + b) / aqis.length).round();

      return _DayPoint(
        shortLabel: '${dt.day}/${dt.month}',
        avgAqi: avgAqi,
        feeling: feelingByDate[dateStr],
      );
    });
  }
}

class _DayPoint {
  final String shortLabel;
  final int? avgAqi;
  final int? feeling;

  const _DayPoint({
    required this.shortLabel,
    required this.avgAqi,
    required this.feeling,
  });
}
