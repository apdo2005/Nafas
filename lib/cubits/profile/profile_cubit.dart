import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/database_helper.dart';
import '../../models/health_models.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({DatabaseHelper? db})
    : _db = db ?? DatabaseHelper.instance,
      super(const ProfileInitial());

  final DatabaseHelper _db;

  Future<void> loadProfile() async {
    emit(const ProfileLoading());
    try {
      final profile = await _db.getUserProfile();
      if (profile == null) {
        emit(const ProfileOnboarding());
      } else {
        emit(ProfileLoaded(profile: profile));
      }
    } catch (_) {
      emit(const ProfileError('تعذر تحميل بيانات الحساب.'));
    }
  }

  Future<void> saveCondition(String conditionType) async {
    await _db.saveUserProfile(conditionType);
    final profile = await _db.getUserProfile();
    if (profile != null) {
      emit(ProfileLoaded(profile: profile));
    }
  }

  Future<void> seedDemoData() async {
    final current = state;
    if (current is! ProfileLoaded || current.busyDemo) return;

    emit(current.copyWith(busyDemo: true, demoMessage: null));

    final today = DateTime.now();
    const demoDays = [
      (aqi: 42, pm25: 16.0, no2: 40.0, status: 'متوسط', feeling: SymptomLog.good, notes: 'التنفس طبيعي'),
      (aqi: 112, pm25: 58.0, no2: 145.0, status: 'خطير', feeling: SymptomLog.bad, notes: 'كحة وضيق تنفس مع الأتربة'),
      (aqi: 74, pm25: 34.0, no2: 95.0, status: 'سيئ', feeling: SymptomLog.moderate, notes: 'عطس خفيف الصبح'),
      (aqi: 126, pm25: 66.0, no2: 160.0, status: 'خطير', feeling: SymptomLog.bad, notes: 'احتقان الأنف وصعوبة في المجهود'),
      (aqi: 38, pm25: 14.0, no2: 35.0, status: 'كويس', feeling: SymptomLog.good, notes: 'يوم هادئ والهوا نضيف'),
      (aqi: 108, pm25: 52.0, no2: 135.0, status: 'خطير', feeling: SymptomLog.bad, notes: 'نهجان بالليل واحتجت البخاخة'),
      (aqi: 62, pm25: 28.0, no2: 88.0, status: 'سيئ', feeling: SymptomLog.moderate, notes: 'إزعاج بسيط وقت الظهيرة'),
    ];

    for (var i = 0; i < demoDays.length; i++) {
      final dt = today.subtract(Duration(days: 6 - i));
      final dateStr =
          '${dt.year.toString().padLeft(4, '0')}-'
          '${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')}';
      final d = demoDays[i];

      if (!await _db.hasAirQualityReading(dateStr, 12)) {
        await _db.insertAirQuality(
          AirQualityLog(
            date: dateStr,
            hour: 12,
            aqi: d.aqi,
            pm25: d.pm25,
            no2: d.no2,
            statusText: d.status,
          ),
        );
      }

      await _db.upsertSymptom(
        SymptomLog(
          date: dateStr,
          feelingLevel: d.feeling,
          notes: d.notes,
        ),
      );
    }

    emit(
      current.copyWith(
        busyDemo: false,
        demoMessage:
            'تم إضافة بيانات آخر 7 أيام بنجاح! تقدر تشوف الشارت والـ PDF دلوقتي.',
      ),
    );
  }
}
