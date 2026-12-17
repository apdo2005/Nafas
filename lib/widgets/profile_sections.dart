import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

const kHealthConditions = [
  (value: 'asthma', label: 'ربو'),
  (value: 'chest', label: 'حساسية صدر'),
  (value: 'allergy', label: 'حساسية أنف'),
  (value: 'heart', label: 'أمراض قلب'),
  (value: 'healthy', label: 'لا أعاني من أي حالة'),
];

class ProfileConditionCard extends StatelessWidget {
  const ProfileConditionCard({
    super.key,
    required this.conditionType,
    required this.onEdit,
  });

  final String conditionType;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final label = kHealthConditions
        .firstWhere(
          (item) => item.value == conditionType,
          orElse: () => (value: conditionType, label: conditionType),
        )
        .label;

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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.health_and_safety_outlined, color: c.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الحالة الصحية الحالية',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: c.accent,
              side: BorderSide(color: c.accent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('تعديل'),
          ),
        ],
      ),
    );
  }
}

class ProfilePdfCard extends StatelessWidget {
  const ProfilePdfCard({
    super.key,
    required this.badAirDays,
    required this.sickDays,
    required this.busyPdf,
    required this.onPreview,
    required this.onShare,
  });

  final int badAirDays;
  final int sickDays;
  final bool busyPdf;
  final VoidCallback onPreview;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D7377), Color(0xFF0A5A5D)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'تقرير طبي جاهز للطبيب',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'يضم حالتك الصحية وإحصائية الارتباط ($badAirDays أيام هواء سيئ / $sickDays أيام أعراض) وسجل آخر 7 أيام.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: busyPdf ? null : onPreview,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primary,
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: Text(
              busyPdf ? 'جاري التجهيز...' : 'أنشئ التقرير الطبي (PDF)',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busyPdf ? null : onShare,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            icon: const Icon(Icons.share_rounded),
            label: const Text('مشاركة التقرير'),
          ),
        ],
      ),
    );
  }
}

Future<String?> showConditionPickerSheet(
  BuildContext context,
  String currentCondition,
) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: context.nafasColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final c = sheetContext.nafasColors;
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'تعديل الحالة الصحية',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              for (final item in kHealthConditions) ...[
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: c.border),
                  ),
                  tileColor: c.surface,
                  title: Text(item.label),
                  trailing: currentCondition == item.value
                      ? Icon(Icons.check_circle_rounded, color: c.accent)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(item.value),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      );
    },
  );
}
