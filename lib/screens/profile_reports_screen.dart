import 'package:flutter/material.dart';

import '../core/database/database_helper.dart';
import '../core/services/pdf_service.dart';
import '../core/theme/app_theme.dart';
import '../models/health_models.dart';

class ProfileReportsScreen extends StatefulWidget {
  const ProfileReportsScreen({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<ProfileReportsScreen> createState() => _ProfileReportsScreenState();
}

class _ProfileReportsScreenState extends State<ProfileReportsScreen> {
  final PdfService _pdfService = const PdfService();

  String _conditionType = 'asthma';
  Map<String, int> _stats = const {'badAirDays': 0, 'sickDays': 0};
  WeeklyLogs _logs = const WeeklyLogs(airQuality: [], symptoms: []);
  bool _loading = true;
  bool _busyPdf = false;
  bool _busyDemo = false;

  static const _conditions = [
    (value: 'asthma', label: 'ربو'),
    (value: 'chest', label: 'حساسية صدر'),
    (value: 'allergy', label: 'حساسية أنف'),
    (value: 'heart', label: 'أمراض قلب'),
    (value: 'healthy', label: 'لا أعاني من أي حالة'),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final profile = await DatabaseHelper.instance.getUserProfile();
    final stats = await DatabaseHelper.instance.getCorrelationStats();
    final logs = await DatabaseHelper.instance.getWeeklyLogs();
    if (!mounted) return;
    setState(() {
      _conditionType = profile?.conditionType ?? 'asthma';
      _stats = stats;
      _logs = logs;
      _loading = false;
    });
  }

  Future<void> _changeCondition() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Directionality(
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
              for (final c in _conditions) ...[
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: Colors.white,
                  title: Text(c.label),
                  trailing: _conditionType == c.value
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(c.value),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );

    if (selected != null && selected != _conditionType) {
      await DatabaseHelper.instance.saveUserProfile(selected);
      await _loadData();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _previewPdf() async {
    setState(() => _busyPdf = true);
    try {
      await _loadData();
      await _pdfService.previewReport(
        conditionType: _conditionType,
        correlationStats: _stats,
        airQualityLogs: _logs.airQuality,
        symptomLogs: _logs.symptoms,
      );
    } finally {
      if (mounted) setState(() => _busyPdf = false);
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _busyPdf = true);
    try {
      await _loadData();
      await _pdfService.shareReport(
        conditionType: _conditionType,
        correlationStats: _stats,
        airQualityLogs: _logs.airQuality,
        symptomLogs: _logs.symptoms,
      );
    } finally {
      if (mounted) setState(() => _busyPdf = false);
    }
  }

  Future<void> _seedDemoData() async {
    if (_busyDemo) return;
    setState(() => _busyDemo = true);

    final db = DatabaseHelper.instance;
    final today = DateTime.now();

    final demoDays = [
      (aqi: 42, pm25: 16.0, no2: 40.0, status: 'متوسط', feeling: SymptomLog.good, notes: 'التنفس طبيعي'),
      (aqi: 112, pm25: 58.0, no2: 145.0, status: 'خطير', feeling: SymptomLog.bad, notes: 'كحة وضيق تنفس مع الأتربة'),
      (aqi: 74, pm25: 34.0, no2: 95.0, status: 'سيئ', feeling: SymptomLog.moderate, notes: 'عطس خفيف الصبح'),
      (aqi: 126, pm25: 66.0, no2: 160.0, status: 'خطير', feeling: SymptomLog.bad, notes: 'احتقان الأنف وصعوبة في المجهود'),
      (aqi: 38, pm25: 14.0, no2: 35.0, status: 'كويس', feeling: SymptomLog.good, notes: 'يوم هادئ والهوا نضيف'),
      (aqi: 108, pm25: 52.0, no2: 135.0, status: 'خطير', feeling: SymptomLog.bad, notes: 'نهجان بالليل واحتجت البخاخة'),
      (aqi: 62, pm25: 28.0, no2: 88.0, status: 'سيئ', feeling: SymptomLog.moderate, notes: 'إزعاج بسيط وقت الظهيرة'),
    ];

    for (var i = 0; i < demoDays.length; i++) {
      final dt = today.subtract(Duration(days: 6 - i));
      final dateStr =
          '${dt.year.toString().padLeft(4, '0')}-'
          '${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')}';
      final d = demoDays[i];

      if (!await db.hasAirQualityReading(dateStr, 12)) {
        await db.insertAirQuality(
          AirQualityLog(
            date: dateStr,
            hour: 12,
            aqi: d.aqi,
            pm25: d.pm25,
            no2: d.no2,
            statusText: d.status,
          ),
        );
      }

      await db.upsertSymptom(
        SymptomLog(
          date: dateStr,
          feelingLevel: d.feeling,
          notes: d.notes,
        ),
      );
    }

    await _loadData();
    widget.onDataChanged?.call();

    if (!mounted) return;
    setState(() => _busyDemo = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إضافة بيانات آخر 7 أيام بنجاح! تقدر تشوف الشارت والـ PDF دلوقتي.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('حسابي والتقارير')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                _buildConditionCard(),
                const SizedBox(height: 14),
                _buildPdfHeroCard(),
                const SizedBox(height: 14),
                _buildInfoNote(),
                const SizedBox(height: 24),
                Center(
                  child: TextButton.icon(
                    onPressed: _busyDemo ? null : _seedDemoData,
                    icon: const Icon(Icons.science_outlined, size: 18),
                    label: Text(
                      _busyDemo
                          ? 'جاري إضافة البيانات...'
                          : 'إضافة بيانات تجريبية (Demo Data)',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildConditionCard() {
    final label = _conditions
        .firstWhere(
          (c) => c.value == _conditionType,
          orElse: () => (value: _conditionType, label: _conditionType),
        )
        .label;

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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.health_and_safety_outlined,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الحالة الصحية الحالية',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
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
            onPressed: _changeCondition,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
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

  Widget _buildPdfHeroCard() {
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
            'يضم حالتك الصحية وإحصائية الارتباط (${_stats['badAirDays']} أيام هواء سيئ / ${_stats['sickDays']} أيام أعراض) وسجل آخر 7 أيام.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _busyPdf ? null : _previewPdf,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primary,
            ),
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: Text(
              _busyPdf ? 'جاري التجهيز...' : 'أنشئ التقرير الطبي (PDF)',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busyPdf ? null : _sharePdf,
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

  Widget _buildInfoNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_user_outlined, color: AppTheme.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'التقرير بيطلع بصيغة PDF منظّمة وباللغة العربية تقدر تشاركها مع دكتورك.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
