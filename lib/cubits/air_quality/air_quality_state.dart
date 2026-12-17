import '../../core/services/ai_health_service.dart';
import '../../core/services/weather_service.dart';

sealed class AirQualityState {
  const AirQualityState();
}

final class AirQualityInitial extends AirQualityState {
  const AirQualityInitial();
}

final class AirQualityLoading extends AirQualityState {
  const AirQualityLoading();
}

final class AirQualityLoaded extends AirQualityState {
  const AirQualityLoaded({
    required this.result,
    required this.assessment,
    required this.conditionType,
    this.lastFeelingLevel,
  });

  final AirQualityResult result;
  final DailyHealthAssessment assessment;
  final String conditionType;
  final int? lastFeelingLevel;
}

final class AirQualityError extends AirQualityState {
  const AirQualityError(this.message);
  final String message;
}
