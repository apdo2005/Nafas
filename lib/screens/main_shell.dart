import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/air_quality/air_quality_cubit.dart';
import '../cubits/analytics/analytics_cubit.dart';
import '../widgets/symptom_checkin_sheet.dart';
import 'air_quality_screen.dart';
import 'analytics_screen.dart';
import 'home_screen.dart';
import 'profile_reports_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    HomeScreen(),
    AirQualityScreen(),
    AnalyticsScreen(),
    ProfileReportsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    context.read<AirQualityCubit>().loadAirQuality();
    context.read<AnalyticsCubit>().loadAnalytics();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nafasColors;

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => SymptomCheckinSheet.show(context),
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        tooltip: 'تسجيل الحالة',
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: c.surface,
        surfaceTintColor: c.surface,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        elevation: 8,
        child: SizedBox(
          height: 62,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.home_rounded, 'الرئيسية'),
              _navItem(1, Icons.air_rounded, 'جودة الهواء'),
              const SizedBox(width: 48), // مساحة للزرار البارز في النص
              _navItem(2, Icons.bar_chart_rounded, 'التحليلات'),
              _navItem(3, Icons.person_outline_rounded, 'حسابي'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final c = context.nafasColors;
    final active = _selectedIndex == index;
    final color = active ? c.accent : c.textSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() => _selectedIndex = index);
        if (index == 2) {
          context.read<AnalyticsCubit>().loadAnalytics();
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
