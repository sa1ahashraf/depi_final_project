import 'package:depi_final_project/core/utils/validators.dart';

/// Extra validators used by the authentication feature.
class AuthValidators {
  AuthValidators._();

  static String? gmail(String? value) {
    final error = AppValidators.email(value);
    if (error != null) return error;
    if (!value!.trim().toLowerCase().endsWith('@gmail.com')) {
      return 'يجب استخدام بريد Gmail (example@gmail.com)';
    }
    return null;
  }

  static String? address(String? value) {
    final error = AppValidators.required(value);
    if (error != null) return error;
    if (value!.trim().length < 10) {
      return 'اكتب العنوان بالتفصيل (10 أحرف على الأقل)';
    }
    return null;
  }

  /// Normalises an Egyptian mobile number to the local 01XXXXXXXXX form.
  static String normalizePhone(String value) {
    var digits = value.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.startsWith('+20')) digits = '0${digits.substring(3)}';
    if (digits.startsWith('0020')) digits = '0${digits.substring(4)}';
    if (!digits.startsWith('0') && digits.length == 10) digits = '0$digits';
    return digits;
  }
}
