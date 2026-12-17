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
    final c = context.nafasColors;
    final riskColor = _riskColor(c, assessment.riskLevel);
    final riskBg = _riskBg(c, assessment.riskLevel);

    return Scaffold(
      appBar: AppBar(title: const Text('توصيات نَفَس')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 15, color: c.accent),
                  const SizedBox(width: 6),
                  Text(
                    'تقييم شخصي ذكي لحالتك',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.accent,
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
              color: c.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: c.border),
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
                        Text(
                          'تقييم النهاردة',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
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
          _buildDangerousHoursCard(context),
          const SizedBox(height: 14),
          _buildBestTimeCard(context),
          const SizedBox(height: 14),
          _buildSeasonalAdviceCard(context),
          const SizedBox(height: 14),
          _buildFactorsCard(context),
          const SizedBox(height: 16),
          Text(
            'معلومات إرشادية للمتابعة اليومية وليست بديلاً عن التشخيص الطبي.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: c.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerousHoursCard(BuildContext context) {
    final c = context.nafasColors;
    final hours = assessment.dangerousHours;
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
              Icon(Icons.schedule_rounded, color: c.danger, size: 20),
              const SizedBox(width: 8),
              const Text(
                'أخطر ساعات اليوم',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hours.isEmpty)
            Text(
              'الحمد لله، مفيش ساعات متوقعة فيها خطر عالي على حالتك خلال الـ 24 ساعة الجاية.',
              style: TextStyle(fontSize: 13, color: c.safe),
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
                        color: c.dangerBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        h,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.danger,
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

  Widget _buildBestTimeCard(BuildContext context) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.all(16),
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
              color: c.safeBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'جودة جيدة',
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

  Widget _buildSeasonalAdviceCard(BuildContext context) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'النصيحة الموسمية والعملية',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: c.accent,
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

  Widget _buildFactorsCard(BuildContext context) {
    final c = context.nafasColors;
    final extras = airResult.extras;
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
            'العوامل المؤثرة على التقييم',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _factorChip(context, 'AQI ${airResult.current.aqi}'),
              _factorChip(
                context,
                'رياح ${extras.windSpeed.toStringAsFixed(0)} كم/س',
              ),
              _factorChip(context, 'رطوبة ${extras.humidity}%'),
              _factorChip(
                context,
                'حرارة ${extras.temperature.toStringAsFixed(0)}°',
              ),
              _factorChip(context, 'الحالة: $conditionType'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _factorChip(BuildContext context, String text) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Color _riskColor(NafasColors c, String level) => switch (level) {
    DailyHealthAssessment.danger => c.danger,
    DailyHealthAssessment.caution => c.caution,
    _ => c.safe,
  };

  Color _riskBg(NafasColors c, String level) => switch (level) {
    DailyHealthAssessment.danger => c.dangerBg,
    DailyHealthAssessment.caution => c.cautionBg,
    _ => c.safeBg,
  };
}
