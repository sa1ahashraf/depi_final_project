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

  @override
  String get languageArabicNative => 'العربية';

  @override
  String get languageEnglishNative => 'English';

  @override
  String get pharmacySearchTitle => 'البحث في جميع الصيدليات';

  @override
  String get analgesicsCategory => 'مسكنات وحرارة';

  @override
  String get coldFluCategory => 'البرد والإنفلونزا';

  @override
  String get vitaminsCategory => 'فيتامينات ومناعة';

  @override
  String get digestiveCategory => 'أدوية الجهاز الهضمي';

  @override
  String get antibioticsCategory => 'مضادات حيوية';

  @override
  String get dermatologyCategory => 'العناية والجلدية';

  @override
  String get heartCategory => 'أدوية الضغط والقلب';

  @override
  String get liveNow => 'مباشر';

  @override
  String get back => 'رجوع';

  @override
  String get locationNotSet => 'اضغط لتحديد موقعك';

  @override
  String locationSummary(Object radius) {
    return 'موقعي الحالي • $radius';
  }

  @override
  String get locationUpdated => 'تم تحديث موقعك، وتُعرض الصيدليات ضمن 15 كم';

  @override
  String get useMyLocation => 'استخدم موقعي الحالي';

  @override
  String get locationServicesDisabled => 'خدمة الموقع غير مفعّلة';

  @override
  String get locationPermissionDenied => 'لم يتم السماح بالوصول إلى موقعك';

  @override
  String get locationPermissionPermanentlyDenied =>
      'تم رفض إذن الموقع نهائياً. افتح الإعدادات للسماح به.';

  @override
  String get locationRequired =>
      'اسمح بالوصول إلى موقعك لعرض الصيدليات القريبة.';

  @override
  String get retryLocation => 'حاول مرة أخرى';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get openSettingsFailed => 'تعذر فتح إعدادات الموقع';

  @override
  String get noNearbyPharmacies => 'لا توجد صيدليات ذات مواقع صحيحة ضمن 15 كم.';

  @override
  String get pharmacyLoadFailed => 'تعذر تحميل الصيدليات القريبة';

  @override
  String locationRequestFailed(Object error) {
    return 'تعذر تحديد موقعك: $error';
  }

  @override
  String get within15Km => 'ضمن 15 كم';

  @override
  String get reviewsTitle => 'تقييمات العملاء';

  @override
  String get noReviews => 'لا توجد تقييمات بعد';

  @override
  String reviewsLoadFailed(Object error) {
    return 'تعذر تحميل التقييمات: $error';
  }

  @override
  String get ratePharmacy => 'قيّم الصيدلية';

  @override
  String get reviewCommentHint => 'اكتب تجربتك (اختياري)';

  @override
  String get submitReview => 'إرسال التقييم';

  @override
  String get reviewSubmitted => 'شكراً لك، تم إرسال تقييمك.';

  @override
  String get reviewAlreadySubmitted => 'سبق أن قيّمت هذا الطلب.';

  @override
  String get manualReturnSubmitted => 'تم إرسال طلب الإرجاع للمراجعة اليدوية.';

  @override
  String get searchMedicineHint =>
      'ابحث عن دواء (مثل Panadol أو باراسيتامول)...';

  @override
  String get filterResults => 'تصفية النتائج';

  @override
  String get nearest => 'الأقرب إليك';

  @override
  String get highestRated => 'الأعلى تقييماً';

  @override
  String get fastestDelivery => 'الأسرع توصيلاً';

  @override
  String get lowestPrice => 'الأقل سعراً';

  @override
  String availablePharmaciesCount(int count) {
    return 'الصيدليات المتاحة ($count)';
  }

  @override
  String medicineSearchResults(Object query) {
    return 'نتائج دواء: \"$query\"';
  }

  @override
  String get pharmacyFiltersTitle => 'خيارات الفلترة والتصفية';

  @override
  String get resetFilters => 'إعادة تعيين';

  @override
  String get pharmacyFilters => 'فلاتر الصيدليات';

  @override
  String get openNowOnly => 'مفتوح الآن فقط';

  @override
  String get openNowOnlyHint => 'إظهار الصيدليات المتاحة للطلب الفوري حالياً';

  @override
  String get verifiedPharmaciesOnly => 'صيدليات معتمدة ومرخصة';

  @override
  String get verifiedPharmaciesHint =>
      'صيدليات موثوقة ومطابقة لمعايير وزارة الصحة';

  @override
  String get fastDeliveryOnly => 'توصيل فوري (أقل من 30 دقيقة)';

  @override
  String get fastDeliveryHint => 'صيدليات ذات سرعة توصيل عالية قريبة منك';

  @override
  String get distanceFilter => 'نطاق المسافة';

  @override
  String get medicineFilters => 'فلاتر الأدوية والمخزون';

  @override
  String get inStockOnly => 'الأدوية المتوفرة بالمخزون فقط';

  @override
  String get inStockOnlyHint => 'استبعاد الأدوية غير المتوفرة حالياً بالصيدلية';

  @override
  String get dosageForm => 'الشكل الصيدلاني:';

  @override
  String get all => 'الكل';

  @override
  String get tablets => 'أقراص';

  @override
  String get capsules => 'كبسولات';

  @override
  String get syrup => 'شراب';

  @override
  String get powderBags => 'فوار / أكياس';

  @override
  String get therapeuticCategory => 'التصنيف الطبي:';

  @override
  String get applyFilters => 'تطبيق الفلاتر';

  @override
  String noPharmaciesForMedicine(Object query) {
    return 'لا توجد صيدليات تتوفر بها أدوية مطابقة لـ \"$query\"';
  }

  @override
  String get noPharmaciesMatchFilters =>
      'لا توجد صيدليات مطابقة للفلاتر المحددة';

  @override
  String get adjustSearchHint =>
      'جرب البحث باسم دواء آخر أو تعديل شروط وخيارات الفلترة';

  @override
  String get resetSearchFilters => 'إعادة تعيين البحث والفلاتر';

  @override
  String get distanceUnavailable => 'المسافة غير متاحة';

  @override
  String distanceInKm(Object distance) {
    return '$distance كم';
  }

  @override
  String startingFrom(Object price) {
    return 'يبدأ من $price';
  }

  @override
  String get viewMedicinesAndOrder => 'عرض الأدوية والطلب';

  @override
  String availableMedicinesCount(int count) {
    return 'الأدوية المتوفرة ($count):';
  }

  @override
  String medicineCount(int count) {
    return '$count دواء';
  }

  @override
  String userGreeting(Object name) {
    return 'مرحباً، $name';
  }

  @override
  String get customerAccount => 'حساب العميل';

  @override
  String get homeTab => 'الرئيسية';

  @override
  String get conversationsTab => 'المحادثات';

  @override
  String get profileTitle => 'حسابي الشخصي';

  @override
  String get profileSubtitle => 'إدارة بياناتك وطلباتك وإعدادات الأمان';

  @override
  String get previousOrders => 'طلباتي السابقة';

  @override
  String get viewAllOrders => 'عرض الكل';

  @override
  String get noPreviousOrders => 'لا توجد طلبات سابقة';

  @override
  String get ordersLoading => 'جارٍ تحميل الطلبات...';

  @override
  String get ordersLoadFailed => 'تعذر تحميل الطلبات';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get accountSecurity => 'إعدادات الحساب والأمان';

  @override
  String get securitySubtitle => 'تعديل بيانات الهاتف والتحكم في وسائل الحماية';

  @override
  String get editProfile => 'تعديل البيانات';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get profileFullName => 'الاسم الكامل';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get emailAddress => 'البريد الإلكتروني';

  @override
  String get emailVerified => 'موثق';

  @override
  String memberSince(Object date) {
    return 'عضو منذ $date';
  }

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmNewPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get passwordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get passwordTooShort => 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل';

  @override
  String get profileSaved => 'تم حفظ بياناتك بنجاح';

  @override
  String get passwordChanged => 'تم تغيير كلمة المرور بنجاح';

  @override
  String get nameRequired => 'يرجى إدخال الاسم الكامل';

  @override
  String get phoneInvalid => 'يرجى إدخال رقم هاتف صحيح';

  @override
  String get profileMissing => 'تعذر العثور على ملفك الشخصي المحفوظ';

  @override
  String get passwordProviderUnavailable =>
      'تغيير كلمة المرور غير متاح لهذا الحساب';

  @override
  String get invalidCurrentPassword => 'كلمة المرور الحالية غير صحيحة';

  @override
  String get reauthenticationRequired =>
      'يرجى تسجيل الدخول مجدداً قبل تغيير كلمة المرور';

  @override
  String get weakPassword => 'كلمة المرور ضعيفة، اختر كلمة مرور أقوى';

  @override
  String get profileNetworkError =>
      'تعذر الاتصال بالخدمة. تحقق من اتصال الإنترنت وحاول مجدداً';

  @override
  String get profileGenericError => 'تعذر إكمال العملية. حاول مجدداً';

  @override
  String get profileLoadFailed => 'تعذر تحميل بيانات الحساب';
}
