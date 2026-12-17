import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/database_helper.dart';
import '../../core/services/ai_health_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/weather_service.dart';
import 'air_quality_state.dart';

class AirQualityCubit extends Cubit<AirQualityState> {
  AirQualityCubit({
    WeatherService? weatherService,
    AiHealthService? aiService,
    DatabaseHelper? db,
  }) : _weatherService = weatherService ?? WeatherService(),
       _aiService = aiService ?? const AiHealthService(),
       _db = db ?? DatabaseHelper.instance,
       super(const AirQualityInitial());

  final WeatherService _weatherService;
  final AiHealthService _aiService;
  final DatabaseHelper _db;
  int? _lastFeelingLevel;

  Future<void> loadAirQuality({String? conditionType}) async {
    debugPrint('[AirQualityCubit] loadAirQuality started');
    emit(const AirQualityLoading());
    try {
      final profile = conditionType == null
          ? await _db.getUserProfile()
          : null;
      final effectiveCondition =
          conditionType ?? profile?.conditionType ?? 'asthma';

      final result = await _weatherService.fetchAirQuality();
      final assessment = _aiService.assess(
        conditionType: effectiveCondition,
        current: result.current,
        next24Hours: result.next24Hours,
        lastFeelingLevel: _lastFeelingLevel,
      );

      // جدولة تنبيه الخطر في الخلفية من غير ما يعطل عرض الشاشة.
      NotificationService.instance
          .scheduleDangerAlert(result.next24Hours, effectiveCondition)
          .catchError((_) {});

      debugPrint('[AirQualityCubit] loadAirQuality success');
      emit(
        AirQualityLoaded(
          result: result,
          assessment: assessment,
          conditionType: effectiveCondition,
          lastFeelingLevel: _lastFeelingLevel,
        ),
      );
    } on WeatherException catch (e) {
      debugPrint('[AirQualityCubit] WeatherException: ${e.message}');
      emit(AirQualityError(e.message));
    } catch (e, st) {
      debugPrint('[AirQualityCubit] Unexpected error: $e\n$st');
      emit(
        const AirQualityError(
          'حصل خطأ غير متوقع، جرّب تسحب لتحت وتحدّث البيانات.',
        ),
      );
    }
  }

  void updateFeelingAndReassess(int feelingLevel) {
    _lastFeelingLevel = feelingLevel;
    final currentState = state;
    if (currentState is! AirQualityLoaded) return;

    final updated = _aiService.assess(
      conditionType: currentState.conditionType,
      current: currentState.result.current,
      next24Hours: currentState.result.next24Hours,
      lastFeelingLevel: feelingLevel,
    );

    emit(
      AirQualityLoaded(
        result: currentState.result,
        assessment: updated,
        conditionType: currentState.conditionType,
        lastFeelingLevel: feelingLevel,
      ),
    );
  }

  void updateConditionAndReassess(String conditionType) {
    final currentState = state;
    if (currentState is! AirQualityLoaded) return;

    final updated = _aiService.assess(
      conditionType: conditionType,
      current: currentState.result.current,
      next24Hours: currentState.result.next24Hours,
      lastFeelingLevel: _lastFeelingLevel,
    );

    NotificationService.instance
        .scheduleDangerAlert(currentState.result.next24Hours, conditionType)
        .catchError((_) {});

    emit(
      AirQualityLoaded(
        result: currentState.result,
        assessment: updated,
        conditionType: conditionType,
        lastFeelingLevel: _lastFeelingLevel,
      ),
    );
  }

  @override
  Future<void> close() {
    _weatherService.dispose();
    return super.close();
  }
}
