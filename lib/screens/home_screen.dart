import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/air_quality/air_quality_cubit.dart';
import '../cubits/air_quality/air_quality_state.dart';
import '../widgets/home_hero_card.dart';
import '../widgets/home_sections.dart';
import '../widgets/symptom_checkin_sheet.dart';
import 'ai_insights_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Scaffold(
      body: SafeArea(
        top: true,
        bottom: false,
        child: RefreshIndicator(
          color: c.primary,
          onRefresh: () => context.read<AirQualityCubit>().loadAirQuality(),
          child: BlocBuilder<AirQualityCubit, AirQualityState>(
            builder: (context, state) {
              if (state is AirQualityInitial || state is AirQualityLoading) {
                return Center(
                  child: CircularProgressIndicator(color: c.primary),
                );
              }

              if (state is AirQualityError) {
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const SizedBox(height: 100),
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 64,
                      color: c.textSecondary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () =>
                          context.read<AirQualityCubit>().loadAirQuality(),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                );
              }

              final loaded = state as AirQualityLoaded;
              final result = loaded.result;
              final assessment = loaded.assessment;
              final hourlyPreview = [
                result.current,
                ...result.next24Hours,
              ].take(6).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                children: [
                  HomeTopHeader(location: result.location),
                  const SizedBox(height: 16),
                  HomeHeroCard(
                    result: result,
                    assessment: assessment,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AiInsightsScreen(
                            assessment: assessment,
                            airResult: result,
                            conditionType: loaded.conditionType,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  HomeBestTimeCard(bestTime: assessment.bestTimeToGoOut),
                  const SizedBox(height: 14),
                  HomeHourlyCard(
                    hours: hourlyPreview,
                    conditionType: loaded.conditionType,
                    lastFeelingLevel: loaded.lastFeelingLevel,
                  ),
                  const SizedBox(height: 14),
                  HomeAdviceCard(advice: assessment.onePracticalAdvice),
                  const SizedBox(height: 14),
                  HomeMiniMetricsRow(
                    result: result,
                    conditionType: loaded.conditionType,
                    lastFeelingLevel: loaded.lastFeelingLevel,
                  ),
                  const SizedBox(height: 14),
                  HomeQuickCheckinCard(
                    onOpenCheckin: ({initialFeelingLevel}) {
                      SymptomCheckinSheet.show(
                        context,
                        initialFeelingLevel: initialFeelingLevel,
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
