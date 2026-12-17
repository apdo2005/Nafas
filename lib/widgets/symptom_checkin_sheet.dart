import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/air_quality/air_quality_cubit.dart';
import '../cubits/analytics/analytics_cubit.dart';
import '../cubits/symptoms/symptoms_cubit.dart';
import '../cubits/symptoms/symptoms_state.dart';
import '../models/health_models.dart';

class SymptomCheckinSheet extends StatefulWidget {
  const SymptomCheckinSheet({super.key, this.initialFeelingLevel});

  final int? initialFeelingLevel;

  /// يفتح نافذة تسجيل الأعراض.
  static Future<void> show(
    BuildContext context, {
    int? initialFeelingLevel,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: SymptomCheckinSheet(initialFeelingLevel: initialFeelingLevel),
      ),
    );
  }

  @override
  State<SymptomCheckinSheet> createState() => _SymptomCheckinSheetState();
}

class _SymptomCheckinSheetState extends State<SymptomCheckinSheet> {
  late int _feelingLevel;
  final Set<String> _selectedSymptoms = {};
  final TextEditingController _notesController = TextEditingController();

  static const _symptomTags = [
    'كحة',
    'ضيق تنفس',
    'عطس',
    'احتقان الأنف',
  ];

  @override
  void initState() {
    super.initState();
    _feelingLevel = widget.initialFeelingLevel ?? SymptomLog.good;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    context.read<SymptomsCubit>().saveSymptom(
      feelingLevel: _feelingLevel,
      selectedSymptoms: _selectedSymptoms,
      notesText: _notesController.text,
      airQualityCubit: context.read<AirQualityCubit>(),
      analyticsCubit: context.read<AnalyticsCubit>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final feelingOptions = [
      (
        level: SymptomLog.good,
        title: 'كويس',
        subtitle: 'نفسي حلوة ومفيش إزعاج',
        icon: Icons.sentiment_satisfied_alt_rounded,
        color: c.safe,
        bg: c.safeBg,
      ),
      (
        level: SymptomLog.moderate,
        title: 'متوسط',
        subtitle: 'فيه شوية إزعاج بس ماشي الحال',
        icon: Icons.sentiment_neutral_rounded,
        color: c.caution,
        bg: c.cautionBg,
      ),
      (
        level: SymptomLog.bad,
        title: 'تعبان',
        subtitle: 'صدري أو أنفي مضايقني',
        icon: Icons.sentiment_dissatisfied_rounded,
        color: c.danger,
        bg: c.dangerBg,
      ),
    ];

    return BlocConsumer<SymptomsCubit, SymptomsState>(
      listener: (context, state) {
        if (state is SymptomsSaved) {
          Navigator.of(context).pop();
        } else if (state is SymptomsError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      builder: (context, state) {
        final saving = state is SymptomsSaving;

        return Container(
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'تسجيل حالتك',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: c.surface,
                        side: BorderSide(color: c.border),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'عامل إيه النهاردة؟',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'اختار إحساسك، وتقدر تضيف أعراض لو حابب',
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
                const SizedBox(height: 14),
                for (final opt in feelingOptions) ...[
                  _buildFeelingCard(context, opt),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                const Text(
                  'عندك أي عرض؟ (اختياري)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _symptomTags.map((tag) {
                    final selected = _selectedSymptoms.contains(tag);
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _selectedSymptoms.remove(tag);
                          } else {
                            _selectedSymptoms.add(tag);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? c.primarySoft : c.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? c.accent : c.border,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 18,
                              color: selected ? c.accent : c.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              tag,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected ? c.accent : c.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'ملاحظات (اختياري)',
                    hintStyle: TextStyle(color: c.textSecondary),
                    filled: true,
                    fillColor: c.surface,
                    contentPadding: const EdgeInsets.all(14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: c.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: c.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: c.accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: saving ? null : _save,
                  child: saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('احفظ حالتك'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeelingCard(
    BuildContext context,
    ({
      int level,
      String title,
      String subtitle,
      IconData icon,
      Color color,
      Color bg,
    }) opt,
  ) {
    final c = context.nafasColors;
    final selected = _feelingLevel == opt.level;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() => _feelingLevel = opt.level),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? c.accent : c.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: opt.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(opt.icon, color: opt.color, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    opt.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    opt.subtitle,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? c.accent : c.border,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
