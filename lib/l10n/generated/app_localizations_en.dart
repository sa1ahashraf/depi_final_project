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
  String get cardPaymob => 'Bank card (Paymob)';

  @override
  String get walletPaymob => 'Mobile wallet (Paymob / Vodafone Cash)';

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
      'Location updated; pharmacies are sorted by distance';

  @override
  String get useMyLocation => 'Use my current location';

  @override
  String get locationServicesDisabled => 'Location services are disabled';

  @override
  String get locationPermissionDenied => 'Location permission was denied';

  @override
  String locationRequestFailed(Object error) {
    return 'Could not determine your location: $error';
  }

  @override
  String get withinFiveKm => 'Within 5 km';

  @override
  String get allPharmacies => 'All Pharmacies';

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
  String get digitalPaymentOnly => 'Digital payment (InstaPay / Vodafone Cash)';

  @override
  String get digitalPaymentHint => 'Show pharmacies accepting digital payments';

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
}
