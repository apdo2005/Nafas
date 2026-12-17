import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'cubits/air_quality/air_quality_cubit.dart';
import 'cubits/analytics/analytics_cubit.dart';
import 'cubits/profile/profile_cubit.dart';
import 'cubits/profile/profile_state.dart';
import 'cubits/symptoms/symptoms_cubit.dart';
import 'cubits/theme/theme_cubit.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NafasApp());
}

class NafasApp extends StatelessWidget {
  const NafasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit()..loadTheme()),
        BlocProvider(create: (_) => ProfileCubit()..loadProfile()),
        BlocProvider(create: (_) => AirQualityCubit()),
        BlocProvider(create: (_) => SymptomsCubit()),
        BlocProvider(create: (_) => AnalyticsCubit()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          final isDark = themeMode == ThemeMode.dark;
          return MaterialApp(
            title: 'نَفَس - Nafas',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: isDark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            home: BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) {
                if (state is ProfileInitial || state is ProfileLoading) {
                  return Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(
                        color: context.nafasColors.primary,
                      ),
                    ),
                  );
                }
                if (state is ProfileOnboarding) {
                  return const OnboardingScreen();
                }
                return const MainShell();
              },
            ),
          );
        },
      ),
    );
  }
}
