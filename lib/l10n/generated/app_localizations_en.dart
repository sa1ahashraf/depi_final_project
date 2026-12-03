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
}
