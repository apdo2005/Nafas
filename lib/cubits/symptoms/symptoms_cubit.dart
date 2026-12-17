import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/database_helper.dart';
import '../../models/health_models.dart';
import '../air_quality/air_quality_cubit.dart';
import '../analytics/analytics_cubit.dart';
import 'symptoms_state.dart';

class SymptomsCubit extends Cubit<SymptomsState> {
  SymptomsCubit({DatabaseHelper? db})
    : _db = db ?? DatabaseHelper.instance,
      super(const SymptomsInitial());

  final DatabaseHelper _db;

  Future<void> saveSymptom({
    required int feelingLevel,
    required Set<String> selectedSymptoms,
    required String notesText,
    AirQualityCubit? airQualityCubit,
    AnalyticsCubit? analyticsCubit,
  }) async {
    emit(const SymptomsSaving());
    try {
      final now = DateTime.now();
      final today =
          '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';

      final parts = <String>[
        if (selectedSymptoms.isNotEmpty) selectedSymptoms.join('، '),
        if (notesText.trim().isNotEmpty) notesText.trim(),
      ];

      final log = SymptomLog(
        date: today,
        feelingLevel: feelingLevel,
        notes: parts.isEmpty ? null : parts.join(' - '),
      );

      await _db.upsertSymptom(log);

      airQualityCubit?.updateFeelingAndReassess(feelingLevel);
      await analyticsCubit?.loadAnalytics();

      emit(SymptomsSaved(feelingLevel));
    } catch (_) {
      emit(const SymptomsError('تعذر حفظ الأعراض، جرّب تاني.'));
    }
  }
}
