import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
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
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  final GlobalKey<AnalyticsScreenState> _analyticsKey =
      GlobalKey<AnalyticsScreenState>();
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    HomeScreen(key: _homeKey),
    const AirQualityScreen(),
    AnalyticsScreen(key: _analyticsKey),
    ProfileReportsScreen(onDataChanged: _refreshAnalytics),
  ];

  void _refreshAnalytics() {
    _analyticsKey.currentState?.refresh();
  }

  Future<void> _openCheckin() async {
    final feeling = await SymptomCheckinSheet.show(context);
    if (feeling != null) {
      _homeKey.currentState?.updateFeelingAndReassess(feeling);
      _refreshAnalytics();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCheckin,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        tooltip: 'تسجيل الحالة',
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        surfaceTintColor: Colors.white,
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
    final active = _selectedIndex == index;
    final color = active ? AppTheme.primary : AppTheme.textSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() => _selectedIndex = index);
        if (index == 2) {
          _refreshAnalytics();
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
