import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currency;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get account;

  /// No description provided for @guestCustomer.
  ///
  /// In en, this message translates to:
  /// **'Guest customer'**
  String get guestCustomer;

  /// No description provided for @unregisteredUser.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get unregisteredUser;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @savedAddresses.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get savedAddresses;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @pharmacies.
  ///
  /// In en, this message translates to:
  /// **'Pharmacies'**
  String get pharmacies;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get myOrders;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping cart and checkout'**
  String get cartTitle;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethod;

  /// No description provided for @cashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cash on delivery'**
  String get cashOnDelivery;

  /// No description provided for @invoiceSummary.
  ///
  /// In en, this message translates to:
  /// **'Order summary'**
  String get invoiceSummary;

  /// No description provided for @medicineSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Selected medicines'**
  String get medicineSubtotal;

  /// No description provided for @deliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee'**
  String get deliveryFee;

  /// No description provided for @finalTotal.
  ///
  /// In en, this message translates to:
  /// **'Final total'**
  String get finalTotal;

  /// No description provided for @multiPharmacyNotice.
  ///
  /// In en, this message translates to:
  /// **'A separate order will be created for each pharmacy.'**
  String get multiPharmacyNotice;

  /// No description provided for @deliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get deliveryAddress;

  /// No description provided for @addAddress.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addAddress;

  /// No description provided for @addNewAddress.
  ///
  /// In en, this message translates to:
  /// **'Add a delivery address'**
  String get addNewAddress;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address label (e.g. home, work)'**
  String get addressLabel;

  /// No description provided for @addressDetails.
  ///
  /// In en, this message translates to:
  /// **'Address details'**
  String get addressDetails;

  /// No description provided for @addressHint.
  ///
  /// In en, this message translates to:
  /// **'Street, building, floor, apartment'**
  String get addressHint;

  /// No description provided for @saveAndUseAddress.
  ///
  /// In en, this message translates to:
  /// **'Save and use this address'**
  String get saveAndUseAddress;

  /// No description provided for @noDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'No delivery address selected. Add an address to continue.'**
  String get noDeliveryAddress;

  /// No description provided for @priceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Price unavailable'**
  String get priceUnavailable;

  /// No description provided for @stockUnknown.
  ///
  /// In en, this message translates to:
  /// **'Stock availability unknown'**
  String get stockUnknown;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @availableBoxes.
  ///
  /// In en, this message translates to:
  /// **'{count} boxes available'**
  String availableBoxes(int count);

  /// No description provided for @selectedItemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A selected item has an unverified price or stock. Remove it or refresh the cart before checkout.'**
  String get selectedItemUnavailable;

  /// No description provided for @checkoutTotal.
  ///
  /// In en, this message translates to:
  /// **'Place order ({amount} EGP)'**
  String checkoutTotal(String amount);

  /// No description provided for @orderHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'My orders and history'**
  String get orderHistoryTitle;

  /// No description provided for @emptyOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get emptyOrders;

  /// No description provided for @searchPharmacies.
  ///
  /// In en, this message translates to:
  /// **'Search pharmacies'**
  String get searchPharmacies;

  /// No description provided for @visitPharmacy.
  ///
  /// In en, this message translates to:
  /// **'View pharmacy'**
  String get visitPharmacy;

  /// No description provided for @paymentPending.
  ///
  /// In en, this message translates to:
  /// **'Payment is being confirmed'**
  String get paymentPending;

  /// No description provided for @paymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get paymentFailed;

  /// No description provided for @paymentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed'**
  String get paymentSuccess;

  /// No description provided for @languageArabicNative.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabicNative;

  /// No description provided for @languageEnglishNative.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishNative;

  /// No description provided for @pharmacySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search all pharmacies'**
  String get pharmacySearchTitle;

  /// No description provided for @analgesicsCategory.
  ///
  /// In en, this message translates to:
  /// **'Pain and fever'**
  String get analgesicsCategory;

  /// No description provided for @coldFluCategory.
  ///
  /// In en, this message translates to:
  /// **'Cold and flu'**
  String get coldFluCategory;

  /// No description provided for @vitaminsCategory.
  ///
  /// In en, this message translates to:
  /// **'Vitamins and immunity'**
  String get vitaminsCategory;

  /// No description provided for @digestiveCategory.
  ///
  /// In en, this message translates to:
  /// **'Digestive health'**
  String get digestiveCategory;

  /// No description provided for @antibioticsCategory.
  ///
  /// In en, this message translates to:
  /// **'Antibiotics'**
  String get antibioticsCategory;

  /// No description provided for @dermatologyCategory.
  ///
  /// In en, this message translates to:
  /// **'Skin care'**
  String get dermatologyCategory;

  /// No description provided for @heartCategory.
  ///
  /// In en, this message translates to:
  /// **'Heart and blood pressure'**
  String get heartCategory;

  /// No description provided for @liveNow.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveNow;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @locationNotSet.
  ///
  /// In en, this message translates to:
  /// **'Tap to set your location'**
  String get locationNotSet;

  /// No description provided for @locationSummary.
  ///
  /// In en, this message translates to:
  /// **'My location • {radius}'**
  String locationSummary(Object radius);

  /// No description provided for @locationUpdated.
  ///
  /// In en, this message translates to:
  /// **'Location updated; showing pharmacies within 15 km'**
  String get locationUpdated;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get useMyLocation;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled'**
  String get locationServicesDisabled;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied. Open settings to allow it.'**
  String get locationPermissionPermanentlyDenied;

  /// No description provided for @locationRequired.
  ///
  /// In en, this message translates to:
  /// **'Allow location access to see nearby pharmacies.'**
  String get locationRequired;

  /// No description provided for @retryLocation.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryLocation;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @openSettingsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open location settings'**
  String get openSettingsFailed;

  /// No description provided for @noNearbyPharmacies.
  ///
  /// In en, this message translates to:
  /// **'No pharmacies with valid locations were found within 15 km.'**
  String get noNearbyPharmacies;

  /// No description provided for @pharmacyLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load nearby pharmacies'**
  String get pharmacyLoadFailed;

  /// No description provided for @locationRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not determine your location: {error}'**
  String locationRequestFailed(Object error);

  /// No description provided for @within15Km.
  ///
  /// In en, this message translates to:
  /// **'Within 15 km'**
  String get within15Km;

  /// No description provided for @reviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer reviews'**
  String get reviewsTitle;

  /// No description provided for @noReviews.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviews;

  /// No description provided for @reviewsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load reviews: {error}'**
  String reviewsLoadFailed(Object error);

  /// No description provided for @ratePharmacy.
  ///
  /// In en, this message translates to:
  /// **'Rate pharmacy'**
  String get ratePharmacy;

  /// No description provided for @reviewCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Your experience (optional)'**
  String get reviewCommentHint;

  /// No description provided for @submitReview.
  ///
  /// In en, this message translates to:
  /// **'Submit review'**
  String get submitReview;

  /// No description provided for @reviewSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your review was submitted.'**
  String get reviewSubmitted;

  /// No description provided for @reviewAlreadySubmitted.
  ///
  /// In en, this message translates to:
  /// **'You already reviewed this order.'**
  String get reviewAlreadySubmitted;

  /// No description provided for @manualReturnSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Your return request was sent for manual review.'**
  String get manualReturnSubmitted;

  /// No description provided for @searchMedicineHint.
  ///
  /// In en, this message translates to:
  /// **'Search medicines (e.g. Panadol or paracetamol)...'**
  String get searchMedicineHint;

  /// No description provided for @filterResults.
  ///
  /// In en, this message translates to:
  /// **'Filter results'**
  String get filterResults;

  /// No description provided for @nearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest to you'**
  String get nearest;

  /// No description provided for @highestRated.
  ///
  /// In en, this message translates to:
  /// **'Highest rated'**
  String get highestRated;

  /// No description provided for @fastestDelivery.
  ///
  /// In en, this message translates to:
  /// **'Fastest delivery'**
  String get fastestDelivery;

  /// No description provided for @lowestPrice.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get lowestPrice;

  /// No description provided for @availablePharmaciesCount.
  ///
  /// In en, this message translates to:
  /// **'Available pharmacies ({count})'**
  String availablePharmaciesCount(int count);

  /// No description provided for @medicineSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Medicine results: \"{query}\"'**
  String medicineSearchResults(Object query);

  /// No description provided for @pharmacyFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter options'**
  String get pharmacyFiltersTitle;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetFilters;

  /// No description provided for @pharmacyFilters.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy filters'**
  String get pharmacyFilters;

  /// No description provided for @openNowOnly.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get openNowOnly;

  /// No description provided for @openNowOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Show pharmacies currently accepting orders'**
  String get openNowOnlyHint;

  /// No description provided for @verifiedPharmaciesOnly.
  ///
  /// In en, this message translates to:
  /// **'Verified pharmacies'**
  String get verifiedPharmaciesOnly;

  /// No description provided for @verifiedPharmaciesHint.
  ///
  /// In en, this message translates to:
  /// **'Show licensed and verified pharmacies'**
  String get verifiedPharmaciesHint;

  /// No description provided for @fastDeliveryOnly.
  ///
  /// In en, this message translates to:
  /// **'Fast delivery (under 30 minutes)'**
  String get fastDeliveryOnly;

  /// No description provided for @fastDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Show nearby pharmacies with faster delivery'**
  String get fastDeliveryHint;

  /// No description provided for @distanceFilter.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distanceFilter;

  /// No description provided for @medicineFilters.
  ///
  /// In en, this message translates to:
  /// **'Medicine and stock filters'**
  String get medicineFilters;

  /// No description provided for @inStockOnly.
  ///
  /// In en, this message translates to:
  /// **'In-stock medicines only'**
  String get inStockOnly;

  /// No description provided for @inStockOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Hide medicines not currently available at the pharmacy'**
  String get inStockOnlyHint;

  /// No description provided for @dosageForm.
  ///
  /// In en, this message translates to:
  /// **'Dosage form:'**
  String get dosageForm;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @tablets.
  ///
  /// In en, this message translates to:
  /// **'Tablets'**
  String get tablets;

  /// No description provided for @capsules.
  ///
  /// In en, this message translates to:
  /// **'Capsules'**
  String get capsules;

  /// No description provided for @syrup.
  ///
  /// In en, this message translates to:
  /// **'Syrup'**
  String get syrup;

  /// No description provided for @powderBags.
  ///
  /// In en, this message translates to:
  /// **'Powder / sachets'**
  String get powderBags;

  /// No description provided for @therapeuticCategory.
  ///
  /// In en, this message translates to:
  /// **'Therapeutic category:'**
  String get therapeuticCategory;

  /// No description provided for @applyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get applyFilters;

  /// No description provided for @noPharmaciesForMedicine.
  ///
  /// In en, this message translates to:
  /// **'No pharmacies have a matching medicine for \"{query}\"'**
  String noPharmaciesForMedicine(Object query);

  /// No description provided for @noPharmaciesMatchFilters.
  ///
  /// In en, this message translates to:
  /// **'No pharmacies match these filters'**
  String get noPharmaciesMatchFilters;

  /// No description provided for @adjustSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Try another medicine or adjust the search filters'**
  String get adjustSearchHint;

  /// No description provided for @resetSearchFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset search and filters'**
  String get resetSearchFilters;

  /// No description provided for @distanceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Distance unavailable'**
  String get distanceUnavailable;

  /// No description provided for @distanceInKm.
  ///
  /// In en, this message translates to:
  /// **'{distance} km'**
  String distanceInKm(Object distance);

  /// No description provided for @startingFrom.
  ///
  /// In en, this message translates to:
  /// **'Starting from {price}'**
  String startingFrom(Object price);

  /// No description provided for @viewMedicinesAndOrder.
  ///
  /// In en, this message translates to:
  /// **'View medicines and order'**
  String get viewMedicinesAndOrder;

  /// No description provided for @availableMedicinesCount.
  ///
  /// In en, this message translates to:
  /// **'Available medicines ({count}):'**
  String availableMedicinesCount(int count);

  /// No description provided for @medicineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} medicines'**
  String medicineCount(int count);

  /// No description provided for @userGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String userGreeting(Object name);

  /// No description provided for @customerAccount.
  ///
  /// In en, this message translates to:
  /// **'Customer account'**
  String get customerAccount;

  /// No description provided for @homeTab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTab;

  /// No description provided for @conversationsTab.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get conversationsTab;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your details, orders, and security'**
  String get profileSubtitle;

  /// No description provided for @previousOrders.
  ///
  /// In en, this message translates to:
  /// **'Previous orders'**
  String get previousOrders;

  /// No description provided for @viewAllOrders.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllOrders;

  /// No description provided for @noPreviousOrders.
  ///
  /// In en, this message translates to:
  /// **'No previous orders'**
  String get noPreviousOrders;

  /// No description provided for @ordersLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading orders...'**
  String get ordersLoading;

  /// No description provided for @ordersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load orders'**
  String get ordersLoadFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @accountSecurity.
  ///
  /// In en, this message translates to:
  /// **'Account and security settings'**
  String get accountSecurity;

  /// No description provided for @securitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update your phone and manage account security'**
  String get securitySubtitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @profileFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get profileFullName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailAddress;

  /// No description provided for @emailVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get emailVerified;

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since {date}'**
  String memberSince(Object date);

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordMismatch;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Your profile was saved'**
  String get profileSaved;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Your password was changed'**
  String get passwordChanged;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get nameRequired;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get phoneInvalid;

  /// No description provided for @profileMissing.
  ///
  /// In en, this message translates to:
  /// **'Your saved profile could not be found'**
  String get profileMissing;

  /// No description provided for @passwordProviderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Password changes are unavailable for this account'**
  String get passwordProviderUnavailable;

  /// No description provided for @invalidCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'The current password is incorrect'**
  String get invalidCurrentPassword;

  /// No description provided for @reauthenticationRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again before changing your password'**
  String get reauthenticationRequired;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password'**
  String get weakPassword;

  /// No description provided for @profileNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet connection and try again'**
  String get profileNetworkError;

  /// No description provided for @profileGenericError.
  ///
  /// In en, this message translates to:
  /// **'The operation could not be completed. Please try again'**
  String get profileGenericError;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load account details'**
  String get profileLoadFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
