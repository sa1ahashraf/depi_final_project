import 'package:firebase_auth/firebase_auth.dart';

/// Thrown for validation / business errors that already carry an Arabic message.
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);

  @override
  String toString() => message;
}

class AuthErrorMapper {
  AuthErrorMapper._();

  static String map(Object error) {
    if (error is AuthFailure) return error.message;
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'البريد الإلكتروني غير صالح';
        case 'user-disabled':
          return 'تم تعطيل هذا الحساب، تواصل مع الدعم';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'البريد الإلكتروني أو كلمة المرور غير صحيحة';
        case 'email-already-in-use':
          return 'هذا البريد الإلكتروني مسجل بالفعل';
        case 'weak-password':
          return 'كلمة المرور ضعيفة، استخدم 8 أحرف على الأقل';
        case 'too-many-requests':
          return 'محاولات كثيرة، حاول مرة أخرى بعد قليل';
        case 'network-request-failed':
          return 'تحقق من اتصالك بالإنترنت وحاول مرة أخرى';
        case 'operation-not-allowed':
          return 'تسجيل الدخول بالبريد وكلمة المرور غير مفعّل في Firebase';
        case 'requires-recent-login':
          return 'سجّل الدخول مرة أخرى للمتابعة';
      }
      return 'حدث خطأ في المصادقة (${error.code})';
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'ليس لديك صلاحية الوصول إلى بيانات الحساب، تواصل مع الدعم';
        case 'unavailable':
        case 'deadline-exceeded':
        case 'network-request-failed':
          return 'تعذر الاتصال بالخادم، تحقق من الإنترنت ثم حاول مرة أخرى';
      }
    }
    return 'حدث خطأ غير متوقع، حاول مرة أخرى';
  }
}
