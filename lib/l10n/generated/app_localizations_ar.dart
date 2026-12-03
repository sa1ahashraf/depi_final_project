// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'الإنجليزية';

  @override
  String get currency => 'ج.م';

  @override
  String get account => 'حسابي';

  @override
  String get guestCustomer => 'عميل مساعد';

  @override
  String get unregisteredUser => 'مستخدم غير مسجل';

  @override
  String get orders => 'الطلبات';

  @override
  String get savedAddresses => 'العناوين المحفوظة';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get pharmacies => 'الصيدليات';

  @override
  String get cart => 'السلة';

  @override
  String get myOrders => 'طلباتي';

  @override
  String get cartTitle => 'سلة المشتريات والدفع';

  @override
  String get paymentMethod => 'طريقة الدفع';

  @override
  String get cashOnDelivery => 'دفع عند الاستلام';

  @override
  String get cardPaymob => 'بطاقة بنكية (Paymob)';

  @override
  String get walletPaymob => 'محفظة إلكترونية (Paymob / Vodafone Cash)';

  @override
  String get invoiceSummary => 'ملخص الفاتورة';

  @override
  String get medicineSubtotal => 'إجمالي الأدوية المحددة';

  @override
  String get deliveryFee => 'رسوم التوصيل';

  @override
  String get finalTotal => 'الإجمالي النهائي';

  @override
  String get multiPharmacyNotice => 'سيتم إنشاء طلب مستقل لكل صيدلية.';

  @override
  String get deliveryAddress => 'عنوان التوصيل';

  @override
  String get addAddress => 'إضافة عنوان';

  @override
  String get addNewAddress => 'إضافة عنوان توصيل جديد';

  @override
  String get home => 'المنزل';

  @override
  String get addressLabel => 'تسمية العنوان (مثال: المنزل، العمل)';

  @override
  String get addressDetails => 'العنوان بالتفصيل';

  @override
  String get addressHint => 'الشارع، رقم العمارة، الدور، الشقة';

  @override
  String get saveAndUseAddress => 'حفظ واستخدام هذا العنوان';

  @override
  String get noDeliveryAddress =>
      'لم يتم تحديد عنوان توصيل. أضف عنوانًا للمتابعة.';

  @override
  String get priceUnavailable => 'السعر غير متاح';

  @override
  String get stockUnknown => 'التوفر غير معروف';

  @override
  String get outOfStock => 'غير متوفر';

  @override
  String availableBoxes(int count) {
    return 'متوفر $count علب';
  }

  @override
  String get selectedItemUnavailable =>
      'سعر أو توفر أحد الأصناف المحددة غير مؤكد. احذفه أو حدّث السلة قبل الدفع.';

  @override
  String checkoutTotal(String amount) {
    return 'تأكيد وإرسال الطلب ($amount ج.م)';
  }

  @override
  String get orderHistoryTitle => 'طلباتي وسجل الطلبات';

  @override
  String get emptyOrders => 'لا توجد طلبات حتى الآن';

  @override
  String get searchPharmacies => 'البحث عن الصيدليات';

  @override
  String get visitPharmacy => 'عرض الصيدلية';

  @override
  String get paymentPending => 'جارٍ تأكيد الدفع';

  @override
  String get paymentFailed => 'فشل الدفع';

  @override
  String get paymentSuccess => 'تم تأكيد الدفع';
}
