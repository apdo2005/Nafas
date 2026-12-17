import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/database_helper.dart';
import '../../core/services/pdf_service.dart';
import 'analytics_state.dart';

class AnalyticsCubit extends Cubit<AnalyticsState> {
  AnalyticsCubit({DatabaseHelper? db, PdfService? pdfService})
    : _db = db ?? DatabaseHelper.instance,
      _pdfService = pdfService ?? const PdfService(),
      super(const AnalyticsInitial());

  final DatabaseHelper _db;
  final PdfService _pdfService;

  Future<void> loadAnalytics() async {
    if (state is AnalyticsInitial) {
      emit(const AnalyticsLoading());
    }
    try {
      final stats = await _db.getCorrelationStats();
      final logs = await _db.getWeeklyLogs();
      emit(AnalyticsLoaded(stats: stats, logs: logs));
    } catch (_) {
      emit(const AnalyticsError('تعذر تحميل بيانات التحليلات.'));
    }
  }

  Future<void> previewPdf(String conditionType) async {
    final loaded = await _ensureLoadedAndBusy();
    if (loaded == null) return;

    try {
      await _pdfService.previewReport(
        conditionType: conditionType,
        correlationStats: loaded.stats,
        airQualityLogs: loaded.logs.airQuality,
        symptomLogs: loaded.logs.symptoms,
      );
    } finally {
      emit(loaded.copyWith(busyPdf: false));
    }
  }

  Future<void> sharePdf(String conditionType) async {
    final loaded = await _ensureLoadedAndBusy();
    if (loaded == null) return;

    try {
      await _pdfService.shareReport(
        conditionType: conditionType,
        correlationStats: loaded.stats,
        airQualityLogs: loaded.logs.airQuality,
        symptomLogs: loaded.logs.symptoms,
      );
    } finally {
      emit(loaded.copyWith(busyPdf: false));
    }
  }

  Future<AnalyticsLoaded?> _ensureLoadedAndBusy() async {
    final stats = await _db.getCorrelationStats();
    final logs = await _db.getWeeklyLogs();
    final loaded = AnalyticsLoaded(stats: stats, logs: logs, busyPdf: true);
    emit(loaded);
    return loaded;
  }
}
