import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/analytics/analytics_cubit.dart';
import '../cubits/analytics/analytics_state.dart';
import '../widgets/analytics_chart_card.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تحليلاتك'),
        actions: [
          IconButton(
            onPressed: () => context.read<AnalyticsCubit>().loadAnalytics(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: c.primary,
        onRefresh: () => context.read<AnalyticsCubit>().loadAnalytics(),
        child: BlocBuilder<AnalyticsCubit, AnalyticsState>(
          builder: (context, state) {
            if (state is AnalyticsInitial || state is AnalyticsLoading) {
              return Center(
                child: CircularProgressIndicator(color: c.primary),
              );
            }

            if (state is AnalyticsError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 80),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              );
            }

            final loaded = state as AnalyticsLoaded;
            final badAirDays = loaded.stats['badAirDays'] ?? 0;
            final sickDays = loaded.stats['sickDays'] ?? 0;

            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AnalyticsStatCard(
                        label: 'أيام هواء سيئ',
                        value: '$badAirDays',
                        sublabel: 'AQI > 100',
                        valueColor: c.caution,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AnalyticsStatCard(
                        label: 'أيام سجلت فيها أعراض',
                        value: '$sickDays',
                        sublabel: 'من أصل 7 أيام',
                        valueColor: c.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AnalyticsCorrelationChart(logs: loaded.logs),
                const SizedBox(height: 14),
                _CorrelationBanner(
                  badAirDays: badAirDays,
                  sickDays: sickDays,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CorrelationBanner extends StatelessWidget {
  const _CorrelationBanner({
    required this.badAirDays,
    required this.sickDays,
  });

  final int badAirDays;
  final int sickDays;

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.trending_up_rounded, color: c.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'خلال $badAirDays أيام كان فيها الهوا سيئ، سجلت أعراض في $sickDays أيام.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
