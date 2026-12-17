import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/air_quality/air_quality_cubit.dart';
import '../cubits/air_quality/air_quality_state.dart';
import '../widgets/air_quality_sections.dart';

class AirQualityScreen extends StatelessWidget {
  const AirQualityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('جودة الهواء'),
        actions: [
          IconButton(
            onPressed: () => context.read<AirQualityCubit>().loadAirQuality(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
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
                  const SizedBox(height: 80),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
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
            final hourly = [result.current, ...result.next24Hours]
                .take(8)
                .toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                AirQualityGaugeCard(
                  current: result.current,
                  assessment: loaded.assessment,
                  conditionType: loaded.conditionType,
                ),
                const SizedBox(height: 14),
                AirQualityPollutantGrid(
                  current: result.current,
                  extras: result.extras,
                  conditionType: loaded.conditionType,
                  lastFeelingLevel: loaded.lastFeelingLevel,
                ),
                const SizedBox(height: 14),
                AirQualityHourlyChart(
                  hourly: hourly,
                  conditionType: loaded.conditionType,
                  lastFeelingLevel: loaded.lastFeelingLevel,
                ),
                const SizedBox(height: 14),
                AirQualityFiveDaysCard(
                  days: result.extras.next5Days,
                  conditionType: loaded.conditionType,
                  lastFeelingLevel: loaded.lastFeelingLevel,
                ),
                const SizedBox(height: 14),
                const AirQualityMeaningCard(),
              ],
            );
          },
        ),
      ),
    );
  }
}
