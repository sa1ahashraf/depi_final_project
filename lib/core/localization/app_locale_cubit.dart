import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocaleCubit extends Cubit<Locale> {
  static const _preferenceKey = 'app_locale';
  final SharedPreferences? preferences;

  AppLocaleCubit({this.preferences})
    : super(_storedLocale(preferences));

  static Locale _storedLocale(SharedPreferences? preferences) =>
      Locale(preferences?.getString(_preferenceKey) == 'en' ? 'en' : 'ar');

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode != 'ar' && locale.languageCode != 'en') {
      throw ArgumentError.value(locale, 'locale', 'Unsupported language.');
    }
    if (preferences != null) {
      final saved = await preferences!.setString(
        _preferenceKey,
        locale.languageCode,
      );
      if (!saved) {
        throw StateError('The selected language could not be saved.');
      }
    }
    emit(locale);
  }
}
