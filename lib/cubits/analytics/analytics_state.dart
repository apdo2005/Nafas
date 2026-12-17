import '../../core/database/database_helper.dart';

sealed class AnalyticsState {
  const AnalyticsState();
}

final class AnalyticsInitial extends AnalyticsState {
  const AnalyticsInitial();
}

final class AnalyticsLoading extends AnalyticsState {
  const AnalyticsLoading();
}

final class AnalyticsLoaded extends AnalyticsState {
  const AnalyticsLoaded({
    required this.stats,
    required this.logs,
    this.busyPdf = false,
  });

  final Map<String, int> stats;
  final WeeklyLogs logs;
  final bool busyPdf;

  AnalyticsLoaded copyWith({
    Map<String, int>? stats,
    WeeklyLogs? logs,
    bool? busyPdf,
  }) {
    return AnalyticsLoaded(
      stats: stats ?? this.stats,
      logs: logs ?? this.logs,
      busyPdf: busyPdf ?? this.busyPdf,
    );
  }
}

final class AnalyticsError extends AnalyticsState {
  const AnalyticsError(this.message);
  final String message;
}
