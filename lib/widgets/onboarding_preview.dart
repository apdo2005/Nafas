import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class OnboardingPreviewIllustration extends StatelessWidget {
  const OnboardingPreviewIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 250,
          height: 250,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.primarySoft.withValues(alpha: 0.7),
          ),
        ),
        Container(
          width: 196,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: c.border),
            boxShadow: [
              BoxShadow(
                color: c.primary.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '62',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                ),
              ),
              Text(
                'AQI',
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
              const SizedBox(height: 6),
              Text(
                'محتاج حرص',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: c.caution,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'الأتربة أعلى من المعتاد',
                style: TextStyle(fontSize: 11, color: c.textSecondary),
              ),
              const SizedBox(height: 12),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniChip(label: 'PM2.5', value: '32'),
                  _MiniChip(label: 'NO₂', value: '21'),
                  _MiniChip(label: 'حرارة', value: '24°'),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'تقييمك الشخصي',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.accent,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 4,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: c.safeBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'آمن نسبياً',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.safe,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 9, color: c.textSecondary),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
