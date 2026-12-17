import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/database/database_helper.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({DatabaseHelper? db})
    : _db = db ?? DatabaseHelper.instance,
      super(ThemeMode.light);

  final DatabaseHelper _db;
  static const _darkModeKey = 'is_dark_mode';

  Future<void> loadTheme() async {
    try {
      final isDark = await _db.getBoolSetting(_darkModeKey);
      emit(isDark ? ThemeMode.dark : ThemeMode.light);
    } catch (_) {
      emit(ThemeMode.light);
    }
  }

  Future<void> toggleTheme(bool isDark) async {
    emit(isDark ? ThemeMode.dark : ThemeMode.light);
    await _db.setBoolSetting(_darkModeKey, isDark);
  }
}
