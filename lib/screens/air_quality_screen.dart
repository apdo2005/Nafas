import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/services/weather_service.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';

class AirQualityScreen extends StatefulWidget {
  const AirQualityScreen({super.key});

  @override
  State<AirQualityScreen> createState() => _AirQualityScreenState();
}

class _AirQualityScreenState extends State<AirQualityScreen> {
  final WeatherService _weatherService = WeatherService();
  AirQualityResult? _result;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _weatherService.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _weatherService.fetchAirQuality();
      if (!mounted) return;
      setState(() {
        _result = res;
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
        _error = 'تعذر تحميل بيانات جودة الهواء.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('جودة الهواء'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_error != null || _result == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Text(
            _error ?? 'مفيش بيانات متاحة',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _load, child: const Text('إعادة المحاولة')),
        ],
      );
    }

    final result = _result!;
    final current = result.current;
    final extras = result.extras;
    final hourly = [current, ...result.next24Hours].take(8).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        _buildGaugeCard(current),
        const SizedBox(height: 14),
        _buildPollutantGrid(current, extras),
        const SizedBox(height: 14),
        _buildHourlyLineChart(hourly),
        const SizedBox(height: 14),
        _buildFiveDaysCard(extras.next5Days),
        const SizedBox(height: 14),
        _buildExplanationsCard(),
      ],
    );
  }

  Widget _buildGaugeCard(AirQualityLog current) {
    final color = _aqiColor(current.aqi);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 9),
              color: color.withValues(alpha: 0.08),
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
                const Text(
                  'AQI',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
              current.statusText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'مؤشر جودة الهواء الأوروبي الحالي (European AQI)',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildPollutantGrid(AirQualityLog current, WeatherExtras extras) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _detailTile(
                title: 'PM2.5',
                value: '${current.pm25.toStringAsFixed(1)} µg/m³',
                badge: current.pm25 > 25 ? 'أعلى من الآمن' : 'داخل الآمن',
                badgeColor: current.pm25 > 25
                    ? AppTheme.cautionAmber
                    : AppTheme.safeGreen,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _detailTile(
                title: 'NO₂',
                value: '${current.no2.toStringAsFixed(1)} µg/m³',
                badge: current.no2 > 120 ? 'مرتفع' : 'داخل الآمن',
                badgeColor: current.no2 > 120
                    ? AppTheme.cautionAmber
                    : AppTheme.safeGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _detailTile(
                title: 'الحرارة',
                value: '${extras.temperature.toStringAsFixed(0)}°C',
                badge: 'الرياح ${extras.windSpeed.toStringAsFixed(0)} كم/س',
                badgeColor: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _detailTile(
                title: 'الرطوبة',
                value: '${extras.humidity}%',
                badge: extras.humidity > 70 ? 'عالية' : 'متوسطة',
                badgeColor: AppTheme.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailTile({
    required String title,
    required String value,
    required String badge,
    required Color badgeColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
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

  Widget _buildHourlyLineChart(List<AirQualityLog> hourly) {
    final spots = [
      for (var i = 0; i < hourly.length; i++)
        FlSpot(i.toDouble(), hourly[i].aqi.toDouble()),
    ];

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
                      reservedSize: 32,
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
                        if (idx < 0 || idx >= hourly.length) {
                          return const SizedBox.shrink();
                        }
                        final h = hourly[idx].hour;
                        final h12 = h % 12 == 0 ? 12 : h % 12;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            idx == 0 ? 'الآن' : '$h12${h < 12 ? 'ص' : 'م'}',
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
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.cautionAmber,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppTheme.cautionAmber.withValues(alpha: 0.14),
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

  Widget _buildFiveDaysCard(List<DailyForecast> days) {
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
          const Text(
            'الأيام الجاية',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _dayChip(days[i], isToday: i == 0)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayChip(DailyForecast day, {required bool isToday}) {
    final color = _aqiColor(day.avgAqi);
    final label = isToday ? 'النهاردة' : day.date.substring(5);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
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
            day.statusText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildExplanationsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppTheme.primary),
              SizedBox(width: 8),
              Text(
                'إيه معنى الأرقام دي؟',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          SizedBox(height: 10),
          _MeaningRow(
            term: 'AQI (مؤشر جودة الهواء)',
            desc: 'رقم يجمع حالة الهوا: أقل من 40 ممتاز، ويزيد مع زيادة التلوث.',
          ),
          SizedBox(height: 8),
          _MeaningRow(
            term: 'PM2.5 (الجسيمات الدقيقة)',
            desc: 'أتربة ودخان دقيق جداً يدخل الرئة، ويفضل يفضل أقل من 25 µg/m³.',
          ),
          SizedBox(height: 8),
          _MeaningRow(
            term: 'NO₂ (ثاني أكسيد النيتروجين)',
            desc: 'غاز ينتج عن عوادم السيارات ويهيّج الشعب الهوائية عند ارتفاعه.',
          ),
        ],
      ),
    );
  }

  Color _aqiColor(int aqi) {
    if (aqi <= 50) return AppTheme.safeGreen;
    if (aqi <= 100) return AppTheme.cautionAmber;
    return AppTheme.dangerRed;
  }
}

class _MeaningRow extends StatelessWidget {
  const _MeaningRow({required this.term, required this.desc});

  final String term;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          term,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
        Text(
          desc,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}
