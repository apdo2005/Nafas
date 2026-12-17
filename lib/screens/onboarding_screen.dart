import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_theme.dart';
import '../cubits/profile/profile_cubit.dart';
import '../widgets/onboarding_preview.dart';
import 'main_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  String _selectedCondition = 'asthma';
  bool _saving = false;

  static const _conditions = [
    (value: 'asthma', label: 'ربو', icon: Icons.air_rounded),
    (value: 'chest', label: 'حساسية صدر', icon: Icons.favorite_border_rounded),
    (value: 'allergy', label: 'حساسية أنف', icon: Icons.masks_rounded),
    (value: 'heart', label: 'أمراض قلب', icon: Icons.monitor_heart_outlined),
    (
      value: 'healthy',
      label: 'لا أعاني من أي حالة',
      icon: Icons.verified_user_outlined,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToConditionStep() {
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _saveAndContinue() async {
    if (_saving) return;
    setState(() => _saving = true);

    await context.read<ProfileCubit>().saveCondition(_selectedCondition);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (index) => setState(() => _currentStep = index),
          children: [
            _buildIntroStep(),
            _buildConditionStep(),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroStep() {
    final c = context.nafasColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.air_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'نَفَس',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: c.accent,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: _goToConditionStep,
                child: Text(
                  'تخطي',
                  style: TextStyle(
                    fontSize: 15,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          const OnboardingPreviewIllustration(),
          const Spacer(),
          const Text(
            'الهوا واحد، وتأثيره مش واحد',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'جودة الهواء بتأثر في كل واحد بشكل مختلف. نَفَس بيقرا الهوا اللي حواليك ويربطه بحالتك الصحية.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.6,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          _buildDots(),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _goToConditionStep,
            child: const Text('التالي'),
          ),
        ],
      ),
    );
  }

  Widget _buildConditionStep() {
    final c = context.nafasColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _pageController.animateToPage(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                ),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                style: IconButton.styleFrom(
                  backgroundColor: c.surface,
                  side: BorderSide(color: c.border),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: 1.0,
                    minHeight: 6,
                    backgroundColor: c.border,
                    color: c.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '2 من 2',
                style: TextStyle(
                  fontSize: 13,
                  color: c.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'عندك أي حالة من دول؟',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'اختار حالتك الصحية عشان نظبطلك التنبيهات والتوصيات اليومية.',
            style: TextStyle(fontSize: 14, color: c.textSecondary),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.separated(
              itemCount: _conditions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = _conditions[index];
                final selected = _selectedCondition == item.value;
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _selectedCondition = item.value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? c.primarySoft : c.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? c.accent : c.border,
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: selected ? c.surface : c.background,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            item.icon,
                            color: selected ? c.accent : c.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: selected ? c.accent : c.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: selected ? c.accent : c.border,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'تقدر تغيّر ده في أي وقت من حسابك',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          const SizedBox(height: 14),
          _buildDots(),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _saving ? null : _saveAndContinue,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('ابدأ الآن'),
          ),
        ],
      ),
    );
  }

  Widget _buildDots() {
    final c = context.nafasColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (index) {
        final active = _currentStep == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? c.accent : c.border,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
