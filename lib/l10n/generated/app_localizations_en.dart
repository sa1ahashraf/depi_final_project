// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get language => 'Language';

  @override
  String get arabic => 'Arabic';

  @override
  String get english => 'English';

  @override
  String get currency => 'EGP';

  @override
  String get account => 'My account';

  @override
  String get guestCustomer => 'Guest customer';

  @override
  String get unregisteredUser => 'Not signed in';

  @override
  String get orders => 'Orders';

  @override
  String get savedAddresses => 'Saved addresses';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get pharmacies => 'Pharmacies';

  @override
  String get cart => 'Cart';

  @override
  String get myOrders => 'My orders';

  @override
  String get cartTitle => 'Shopping cart and checkout';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get cashOnDelivery => 'Cash on delivery';

  @override
  String get invoiceSummary => 'Order summary';

  @override
  String get medicineSubtotal => 'Selected medicines';

  @override
  String get deliveryFee => 'Delivery fee';

  @override
  String get finalTotal => 'Final total';

  @override
  String get multiPharmacyNotice =>
      'A separate order will be created for each pharmacy.';

  @override
  String get deliveryAddress => 'Delivery address';

  @override
  String get addAddress => 'Add address';

  @override
  String get addNewAddress => 'Add a delivery address';

  @override
  String get home => 'Home';

  @override
  String get addressLabel => 'Address label (e.g. home, work)';

  @override
  String get addressDetails => 'Address details';

  @override
  String get addressHint => 'Street, building, floor, apartment';

  @override
  String get saveAndUseAddress => 'Save and use this address';

  @override
  String get noDeliveryAddress =>
      'No delivery address selected. Add an address to continue.';

  @override
  String get priceUnavailable => 'Price unavailable';

  @override
  String get stockUnknown => 'Stock availability unknown';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String availableBoxes(int count) {
    return '$count boxes available';
  }

  @override
  String get selectedItemUnavailable =>
      'A selected item has an unverified price or stock. Remove it or refresh the cart before checkout.';

  @override
  String checkoutTotal(String amount) {
    return 'Place order ($amount EGP)';
  }

  @override
  String get orderHistoryTitle => 'My orders and history';

  @override
  String get emptyOrders => 'No orders yet';

  @override
  String get searchPharmacies => 'Search pharmacies';

  @override
  String get visitPharmacy => 'View pharmacy';

  @override
  String get paymentPending => 'Payment is being confirmed';

  @override
  String get paymentFailed => 'Payment failed';

  @override
  String get paymentSuccess => 'Payment confirmed';

  @override
  String get languageArabicNative => 'العربية';

  @override
  String get languageEnglishNative => 'English';

  @override
  String get pharmacySearchTitle => 'Search all pharmacies';

  @override
  String get analgesicsCategory => 'Pain and fever';

  @override
  String get coldFluCategory => 'Cold and flu';

  @override
  String get vitaminsCategory => 'Vitamins and immunity';

  @override
  String get digestiveCategory => 'Digestive health';

  @override
  String get antibioticsCategory => 'Antibiotics';

  @override
  String get dermatologyCategory => 'Skin care';

  @override
  String get heartCategory => 'Heart and blood pressure';

  @override
  String get liveNow => 'Live';

  @override
  String get back => 'Back';

  @override
  String get locationNotSet => 'Tap to set your location';

  @override
  String locationSummary(Object radius) {
    return 'My location • $radius';
  }

  @override
  String get locationUpdated =>
      'Location updated; showing pharmacies within 15 km';

  @override
  String get useMyLocation => 'Use my current location';

  @override
  String get locationServicesDisabled => 'Location services are disabled';

  @override
  String get locationPermissionDenied => 'Location permission was denied';

  @override
  String get locationPermissionPermanentlyDenied =>
      'Location permission is permanently denied. Open settings to allow it.';

  @override
  String get locationRequired =>
      'Allow location access to see nearby pharmacies.';

  @override
  String get retryLocation => 'Try again';

  @override
  String get openSettings => 'Open settings';

  @override
  String get openSettingsFailed => 'Could not open location settings';

  @override
  String get noNearbyPharmacies =>
      'No pharmacies with valid locations were found within 15 km.';

  @override
  String get pharmacyLoadFailed => 'Could not load nearby pharmacies';

  @override
  String locationRequestFailed(Object error) {
    return 'Could not determine your location: $error';
  }

  @override
  String get within15Km => 'Within 15 km';

  @override
  String get reviewsTitle => 'Customer reviews';

  @override
  String get noReviews => 'No reviews yet';

  @override
  String reviewsLoadFailed(Object error) {
    return 'Could not load reviews: $error';
  }

  @override
  String get ratePharmacy => 'Rate pharmacy';

  @override
  String get reviewCommentHint => 'Your experience (optional)';

  @override
  String get submitReview => 'Submit review';

  @override
  String get reviewSubmitted => 'Thank you. Your review was submitted.';

  @override
  String get reviewAlreadySubmitted => 'You already reviewed this order.';

  @override
  String get manualReturnSubmitted =>
      'Your return request was sent for manual review.';

  @override
  String get searchMedicineHint =>
      'Search medicines (e.g. Panadol or paracetamol)...';

  @override
  String get filterResults => 'Filter results';

  @override
  String get nearest => 'Nearest to you';

  @override
  String get highestRated => 'Highest rated';

  @override
  String get fastestDelivery => 'Fastest delivery';

  @override
  String get lowestPrice => 'Lowest price';

  @override
  String availablePharmaciesCount(int count) {
    return 'Available pharmacies ($count)';
  }

  @override
  String medicineSearchResults(Object query) {
    return 'Medicine results: \"$query\"';
  }

  @override
  String get pharmacyFiltersTitle => 'Filter options';

  @override
  String get resetFilters => 'Reset';

  @override
  String get pharmacyFilters => 'Pharmacy filters';

  @override
  String get openNowOnly => 'Open now';

  @override
  String get openNowOnlyHint => 'Show pharmacies currently accepting orders';

  @override
  String get verifiedPharmaciesOnly => 'Verified pharmacies';

  @override
  String get verifiedPharmaciesHint => 'Show licensed and verified pharmacies';

  @override
  String get fastDeliveryOnly => 'Fast delivery (under 30 minutes)';

  @override
  String get fastDeliveryHint => 'Show nearby pharmacies with faster delivery';

  @override
  String get distanceFilter => 'Distance';

  @override
  String get medicineFilters => 'Medicine and stock filters';

  @override
  String get inStockOnly => 'In-stock medicines only';

  @override
  String get inStockOnlyHint =>
      'Hide medicines not currently available at the pharmacy';

  @override
  String get dosageForm => 'Dosage form:';

  @override
  String get all => 'All';

  @override
  String get tablets => 'Tablets';

  @override
  String get capsules => 'Capsules';

  @override
  String get syrup => 'Syrup';

  @override
  String get powderBags => 'Powder / sachets';

  @override
  String get therapeuticCategory => 'Therapeutic category:';

  @override
  String get applyFilters => 'Apply filters';

  @override
  String noPharmaciesForMedicine(Object query) {
    return 'No pharmacies have a matching medicine for \"$query\"';
  }

  @override
  String get noPharmaciesMatchFilters => 'No pharmacies match these filters';

  @override
  String get adjustSearchHint =>
      'Try another medicine or adjust the search filters';

  @override
  String get resetSearchFilters => 'Reset search and filters';

  @override
  String get distanceUnavailable => 'Distance unavailable';

  @override
  String distanceInKm(Object distance) {
    return '$distance km';
  }

  @override
  String startingFrom(Object price) {
    return 'Starting from $price';
  }

  @override
  String get viewMedicinesAndOrder => 'View medicines and order';

  @override
  String availableMedicinesCount(int count) {
    return 'Available medicines ($count):';
  }

  @override
  String medicineCount(int count) {
    return '$count medicines';
  }

  @override
  String userGreeting(Object name) {
    return 'Hello, $name';
  }

  @override
  String get customerAccount => 'Customer account';

  @override
  String get homeTab => 'Home';

  @override
  String get conversationsTab => 'Conversations';

  @override
  String get profileTitle => 'My profile';

  @override
  String get profileSubtitle => 'Manage your details, orders, and security';

  @override
  String get previousOrders => 'Previous orders';

  @override
  String get viewAllOrders => 'View all';

  @override
  String get noPreviousOrders => 'No previous orders';

  @override
  String get ordersLoading => 'Loading orders...';

  @override
  String get ordersLoadFailed => 'Could not load orders';

  @override
  String get retry => 'Retry';

  @override
  String get accountSecurity => 'Account and security settings';

  @override
  String get securitySubtitle =>
      'Update your phone and manage account security';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get profileFullName => 'Full name';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get emailAddress => 'Email address';

  @override
  String get emailVerified => 'Verified';

  @override
  String memberSince(Object date) {
    return 'Member since $date';
  }

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get passwordMismatch => 'Passwords do not match';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters';

  @override
  String get profileSaved => 'Your profile was saved';

  @override
  String get passwordChanged => 'Your password was changed';

  @override
  String get nameRequired => 'Enter your full name';

  @override
  String get phoneInvalid => 'Enter a valid phone number';

  @override
  String get profileMissing => 'Your saved profile could not be found';

  @override
  String get passwordProviderUnavailable =>
      'Password changes are unavailable for this account';

  @override
  String get invalidCurrentPassword => 'The current password is incorrect';

  @override
  String get reauthenticationRequired =>
      'Please sign in again before changing your password';

  @override
  String get weakPassword => 'Choose a stronger password';

  @override
  String get profileNetworkError =>
      'Could not connect. Check your internet connection and try again';

  @override
  String get profileGenericError =>
      'The operation could not be completed. Please try again';

  @override
  String get profileLoadFailed => 'Could not load account details';
}
