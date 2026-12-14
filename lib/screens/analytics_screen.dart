import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => AnalyticsScreenState();
}

class AnalyticsScreenState extends State<AnalyticsScreen> {
  Map<String, int> _stats = const {'badAirDays': 0, 'sickDays': 0};
  WeeklyLogs _logs = const WeeklyLogs(airQuality: [], symptoms: []);
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final stats = await DatabaseHelper.instance.getCorrelationStats();
    final logs = await DatabaseHelper.instance.getWeeklyLogs();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _logs = logs;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final badAirDays = _stats['badAirDays'] ?? 0;
    final sickDays = _stats['sickDays'] ?? 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('تحليلاتك'),
        actions: [
          IconButton(
            onPressed: refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: refresh,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          label: 'أيام هواء سيئ',
                          value: '$badAirDays',
                          sublabel: 'AQI > 100',
                          valueColor: AppTheme.cautionAmber,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard(
                          label: 'أيام سجلت فيها أعراض',
                          value: '$sickDays',
                          sublabel: 'من أصل 7 أيام',
                          valueColor: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildCorrelationChart(),
                  const SizedBox(height: 14),
                  _buildCorrelationBanner(badAirDays, sickDays),
                ],
              ),
      ),
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required String sublabel,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildCorrelationChart() {
    final days = _last7DaysData();
    final hasAnyData = days.any((d) => d.avgAqi != null || d.feeling != null);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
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
                  _legendDot(AppTheme.primary, 'جودة الهواء'),
                  const SizedBox(width: 10),
                  _legendDot(AppTheme.dangerRed, 'شدة الأعراض'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!hasAnyData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'مفيش قراءات مسجلة لسه. سجل حالتك أو استخدم البيانات التجريبية من صفحة حسابي.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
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
                        const FlLine(color: AppTheme.border, strokeWidth: 1),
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
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.textSecondary,
                          ),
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
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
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
                      color: AppTheme.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.primary.withValues(alpha: 0.12),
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
                      color: AppTheme.dangerRed,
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

  Widget _legendDot(Color color, String label) {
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
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildCorrelationBanner(int badAirDays, int sickDays) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.trending_up_rounded, color: AppTheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'خلال $badAirDays أيام كان فيها الهوا سيئ، سجلت أعراض في $sickDays أيام.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_DayPoint> _last7DaysData() {
    final aqiByDate = <String, List<int>>{};
    for (final log in _logs.airQuality) {
      aqiByDate.putIfAbsent(log.date, () => []).add(log.aqi);
    }
    final feelingByDate = <String, int>{
      for (final s in _logs.symptoms) s.date: s.feelingLevel,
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
