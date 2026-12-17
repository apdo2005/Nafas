import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/air_quality/air_quality_cubit.dart';
import '../cubits/analytics/analytics_cubit.dart';
import '../cubits/analytics/analytics_state.dart';
import '../cubits/profile/profile_cubit.dart';
import '../cubits/profile/profile_state.dart';
import '../cubits/theme/theme_cubit.dart';
import '../widgets/profile_sections.dart';

class ProfileReportsScreen extends StatelessWidget {
  const ProfileReportsScreen({super.key});

  Future<void> _changeCondition(
    BuildContext context,
    String currentCondition,
  ) async {
    final selected = await showConditionPickerSheet(context, currentCondition);
    if (selected != null && selected != currentCondition && context.mounted) {
      await context.read<ProfileCubit>().saveCondition(selected);
      if (context.mounted) {
        context.read<AirQualityCubit>().updateConditionAndReassess(selected);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Scaffold(
      appBar: AppBar(title: const Text('حسابي والتقارير')),
      body: BlocListener<ProfileCubit, ProfileState>(
        listenWhen: (prev, curr) =>
            curr is ProfileLoaded && curr.demoMessage != null,
        listener: (context, state) {
          if (state is ProfileLoaded && state.demoMessage != null) {
            context.read<AnalyticsCubit>().loadAnalytics();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.demoMessage!)),
            );
          }
        },
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, profileState) {
            if (profileState is! ProfileLoaded) {
              return Center(
                child: CircularProgressIndicator(color: c.primary),
              );
            }

            final conditionType = profileState.profile.conditionType;

            return BlocBuilder<AnalyticsCubit, AnalyticsState>(
              builder: (context, analyticsState) {
                final stats = analyticsState is AnalyticsLoaded
                    ? analyticsState.stats
                    : const {'badAirDays': 0, 'sickDays': 0};
                final busyPdf = analyticsState is AnalyticsLoaded
                    ? analyticsState.busyPdf
                    : false;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  children: [
                    ProfileConditionCard(
                      conditionType: conditionType,
                      onEdit: () => _changeCondition(context, conditionType),
                    ),
                    const SizedBox(height: 14),
                    const _DarkModeSwitchCard(),
                    const SizedBox(height: 14),
                    ProfilePdfCard(
                      badAirDays: stats['badAirDays'] ?? 0,
                      sickDays: stats['sickDays'] ?? 0,
                      busyPdf: busyPdf,
                      onPreview: () => context
                          .read<AnalyticsCubit>()
                          .previewPdf(conditionType),
                      onShare: () => context
                          .read<AnalyticsCubit>()
                          .sharePdf(conditionType),
                    ),
                    const SizedBox(height: 14),
                    const _PdfInfoNote(),
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton.icon(
                        onPressed: profileState.busyDemo
                            ? null
                            : () => context.read<ProfileCubit>().seedDemoData(),
                        icon: const Icon(Icons.science_outlined, size: 18),
                        label: Text(
                          profileState.busyDemo
                              ? 'جاري إضافة البيانات...'
                              : 'إضافة بيانات تجريبية (Demo Data)',
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _DarkModeSwitchCard extends StatelessWidget {
  const _DarkModeSwitchCard();

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    final isDark = context.watch<ThemeCubit>().state == ThemeMode.dark;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: SwitchListTile(
        value: isDark,
        onChanged: (value) => context.read<ThemeCubit>().toggleTheme(value),
        activeThumbColor: c.accent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        secondary: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: c.primarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: c.accent,
          ),
        ),
        title: const Text(
          'الوضع الليلي',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          isDark ? 'مفعّل' : 'مغلق (الوضع الفاتح)',
          style: TextStyle(fontSize: 12, color: c.textSecondary),
        ),
      ),
    );
  }
}

class _PdfInfoNote extends StatelessWidget {
  const _PdfInfoNote();

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: c.accent),
          const SizedBox(width: 10),
          const Expanded(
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
