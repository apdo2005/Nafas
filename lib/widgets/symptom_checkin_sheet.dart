import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';

class SymptomCheckinSheet extends StatefulWidget {
  const SymptomCheckinSheet({super.key, this.initialFeelingLevel});

  final int? initialFeelingLevel;

  /// يفتح نافذة تسجيل الأعراض ويرجع مستوى الإحساس (1 أو 2 أو 3) لو المستخدم حفظ.
  static Future<int?> show(
    BuildContext context, {
    int? initialFeelingLevel,
  }) {
    return showModalBottomSheet<int>(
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
  bool _saving = false;

  static const _symptomTags = [
    'كحة',
    'ضيق تنفس',
    'عطس',
    'احتقان الأنف',
  ];

  static const _feelingOptions = [
    (
      level: SymptomLog.good,
      title: 'كويس',
      subtitle: 'نفسي حلوة ومفيش إزعاج',
      icon: Icons.sentiment_satisfied_alt_rounded,
      color: AppTheme.safeGreen,
      bg: AppTheme.safeBg,
    ),
    (
      level: SymptomLog.moderate,
      title: 'متوسط',
      subtitle: 'فيه شوية إزعاج بس ماشي الحال',
      icon: Icons.sentiment_neutral_rounded,
      color: AppTheme.cautionAmber,
      bg: AppTheme.cautionBg,
    ),
    (
      level: SymptomLog.bad,
      title: 'تعبان',
      subtitle: 'صدري أو أنفي مضايقني',
      icon: Icons.sentiment_dissatisfied_rounded,
      color: AppTheme.dangerRed,
      bg: AppTheme.dangerBg,
    ),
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

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final parts = <String>[
      if (_selectedSymptoms.isNotEmpty) _selectedSymptoms.join('، '),
      if (_notesController.text.trim().isNotEmpty)
        _notesController.text.trim(),
    ];

    final log = SymptomLog(
      date: today,
      feelingLevel: _feelingLevel,
      notes: parts.isEmpty ? null : parts.join(' - '),
    );

    await DatabaseHelper.instance.upsertSymptom(log);

    if (!mounted) return;
    Navigator.of(context).pop(_feelingLevel);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                  color: AppTheme.border,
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.border),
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
            const Text(
              'اختار إحساسك، وتقدر تضيف أعراض لو حابب',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            for (final opt in _feelingOptions) ...[
              _buildFeelingCard(opt),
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
                      color: selected ? AppTheme.primaryLight : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? AppTheme.primary : AppTheme.border,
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
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tag,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.textPrimary,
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
                hintStyle: const TextStyle(color: AppTheme.textSecondary),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppTheme.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppTheme.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppTheme.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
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
  }

  Widget _buildFeelingCard(
    ({
      int level,
      String title,
      String subtitle,
      IconData icon,
      Color color,
      Color bg,
    }) opt,
  ) {
    final selected = _feelingLevel == opt.level;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() => _feelingLevel = opt.level),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.border,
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
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? AppTheme.primary : AppTheme.border,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
