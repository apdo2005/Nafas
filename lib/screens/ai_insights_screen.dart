import 'package:flutter/material.dart';

import '../core/services/ai_health_service.dart';
import '../core/services/weather_service.dart';
import '../core/theme/app_theme.dart';

class AiInsightsScreen extends StatelessWidget {
  const AiInsightsScreen({
    super.key,
    required this.assessment,
    required this.airResult,
    required this.conditionType,
  });

  final DailyHealthAssessment assessment;
  final AirQualityResult airResult;
  final String conditionType;

  @override
  Widget build(BuildContext context) {
    final riskColor = _riskColor(assessment.riskLevel);
    final riskBg = _riskBg(assessment.riskLevel);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('توصيات نَفَس')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 15, color: AppTheme.primary),
                  SizedBox(width: 6),
                  Text(
                    'تقييم شخصي ذكي لحالتك',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: riskBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.verified_user_outlined,
                        color: riskColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'تقييم النهاردة',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          assessment.riskLevel,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: riskColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  assessment.explanation,
                  style: const TextStyle(fontSize: 14, height: 1.65),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildDangerousHoursCard(),
          const SizedBox(height: 14),
          _buildBestTimeCard(),
          const SizedBox(height: 14),
          _buildSeasonalAdviceCard(),
          const SizedBox(height: 14),
          _buildFactorsCard(),
          const SizedBox(height: 16),
          const Text(
            'معلومات إرشادية للمتابعة اليومية وليست بديلاً عن التشخيص الطبي.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerousHoursCard() {
    final hours = assessment.dangerousHours;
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
          const Row(
            children: [
              Icon(Icons.schedule_rounded, color: AppTheme.dangerRed, size: 20),
              SizedBox(width: 8),
              Text(
                'أخطر ساعات اليوم',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hours.isEmpty)
            const Text(
              'الحمد لله، مفيش ساعات متوقعة فيها خطر عالي على حالتك خلال الـ 24 ساعة الجاية.',
              style: TextStyle(fontSize: 13, color: AppTheme.safeGreen),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: hours
                  .map(
                    (h) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        h,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.dangerRed,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildBestTimeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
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
            child: const Icon(Icons.wb_sunny_outlined, color: AppTheme.primary),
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
                Text(
                  assessment.bestTimeToGoOut,
                  style: const TextStyle(
                    fontSize: 15,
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
              'جودة جيدة',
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

  Widget _buildSeasonalAdviceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'النصيحة الموسمية والعملية',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            assessment.onePracticalAdvice,
            style: const TextStyle(fontSize: 14, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildFactorsCard() {
    final extras = airResult.extras;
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
            'العوامل المؤثرة على التقييم',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _factorChip('AQI ${airResult.current.aqi}'),
              _factorChip('رياح ${extras.windSpeed.toStringAsFixed(0)} كم/س'),
              _factorChip('رطوبة ${extras.humidity}%'),
              _factorChip('حرارة ${extras.temperature.toStringAsFixed(0)}°'),
              _factorChip('الحالة: $conditionType'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _factorChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Color _riskColor(String level) => switch (level) {
    DailyHealthAssessment.danger => AppTheme.dangerRed,
    DailyHealthAssessment.caution => AppTheme.cautionAmber,
    _ => AppTheme.safeGreen,
  };

  Color _riskBg(String level) => switch (level) {
    DailyHealthAssessment.danger => AppTheme.dangerBg,
    DailyHealthAssessment.caution => AppTheme.cautionBg,
    _ => AppTheme.safeBg,
  };
}
