import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/models/address_model.dart';
import 'package:depi_final_project/core/theme/app_theme.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/cart/data/services/paymob_service.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/orders/data/repositories/firebase_customer_order_repository.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:depi_final_project/features/customer/shared/widgets/customer_bottom_nav_bar.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class FakePaymobService extends PaymobService {
  final StreamController<PaymobPaymentStatus> _paymentController =
      StreamController<PaymobPaymentStatus>.broadcast();
  var _sessionNumber = 0;
  String? openedCheckoutUrl;

  @override
  Future<PaymobCheckoutSession> createPaymentIntention({
    required String paymentMethodCode,
    required String customerPhone,
    required int expectedAmountCents,
    required List<Map<String, Object?>> items,
    required Map<String, Object?> deliveryAddress,
  }) async {
    _sessionNumber++;
    return PaymobCheckoutSession(
      sessionId: 'session_$_sessionNumber',
      checkoutUrl: 'https://paymob.test/checkout',
      amountCents: 6000,
    );
  }

  @override
  Future<bool> openCheckout(String checkoutUrl) async {
    openedCheckoutUrl = checkoutUrl;
    return true;
  }

  @override
  Stream<PaymobPaymentStatus> watchPaymentSession(String sessionId) =>
      _paymentController.stream;

  void confirmPayment() {
    _paymentController.add(
      const PaymobPaymentStatus(
        status: 'paid',
        orderIds: ['server-created-order'],
        transactionId: 'paymob-transaction',
      ),
    );
  }

  Future<void> dispose() => _paymentController.close();
}

void main() {
  final now = DateTime(2026, 12, 1, 12, 0);

  final pharmacy = PharmacyDetailModel(
    id: 'pharmacy_el_ezaby',
    name: 'صيدليات العزبي',
    address: 'ميدان الحرية، المعادي',
    rating: 4.7,
    distanceKm: 1.4,
    isOpen: true,
    isVerified: true,
    deliveryTime: '25-35 دقيقة',
    paymentMethods: const [
      'إكسترا باي InstaPay',
      'فودافون كاش',
      'دفع عند الاستلام',
    ],
    createdAt: now,
    updatedAt: now,
  );

  final medicine = PharmacyInventoryItemModel(
    id: 'pharmacy_el_ezaby_inv_1',
    pharmacyId: 'pharmacy_el_ezaby',
    medicineId: 'med_1',
    name: 'Panadol Extra',
    genericName: 'باراسيتامول',
    description: 'مسكن للصداع',
    category: 'مسكنات وحرارة',
    price: 45.0,
    quantity: 10,
    unitDescription: '24 قرص',
    form: MedicineForm.tablet,
    isAvailable: true,
    publicVisible: true,
    updatedAt: now,
  );

  test('Per-user isolation: switching users clears previous local orders and addresses', () async {
    final repo = FirebaseCustomerOrderRepository(
      enableFirestoreSync: false,
      seedDemoData: false,
    );
    repo.setAuthenticatedCustomerId('user_a');
    await repo.saveAddress(
      AddressModel(
        id: '',
        userId: 'user_a',
        label: 'المنزل',
        address: 'شارع 9، المعادي',
        phone: '01012345678',
        latitude: 29.96,
        longitude: 31.25,
        isDefault: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    expect((await repo.getSavedAddresses('user_a')).length, 1);

    // Switch to user_b -> user_a data must not leak
    repo.setAuthenticatedCustomerId('user_b');
    expect((await repo.getSavedAddresses('user_b')).isEmpty, true);
    repo.dispose();
  });

  test('AddressModel restores legacy saved address fields', () {
    final address = AddressModel.fromMap({
      'uid': 'user_a',
      'title': 'المنزل',
      'addressLine': 'شارع 9، المعادي',
      'phoneNumber': '01012345678',
    }, documentId: 'legacy-address');

    expect(address.id, 'legacy-address');
    expect(address.userId, 'user_a');
    expect(address.label, 'المنزل');
    expect(address.address, 'شارع 9، المعادي');
    expect(address.phone, '01012345678');
  });

  test(
    'MedicineApiService uses catalog prices without inventing pharmacy stock',
    () async {
      var requestCount = 0;
      final mockClient = MockClient((request) async {
        requestCount++;
        expect(request.url.host, 'raw.githubusercontent.com');
        expect(
          request.url.path,
          '/karem505/egyptian-drug-database/82809ebb972adf976d5301689cdab68b00346f71/data/egyptian-drugs.json',
        );
        expect(request.url.queryParameters, isEmpty);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {
                'commercial_name_en': 'PANADOL EXTRA 24 F.C.TABS.',
                'commercial_name_ar': 'بانادول إكسترا',
                'scientific_name': 'PARACETAMOL + CAFFEINE',
                'manufacturer': 'GSK',
                'drug_class': 'ANALGESIC',
                'route': 'ORAL.SOLID',
                'price_egp': 64.5,
              },
              {
                'commercial_name_en': 'PANADOL EXTRA INVALID PRICE',
                'scientific_name': 'PARACETAMOL',
                'route': 'ORAL.SOLID',
              },
            ]),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = MedicineApiService(client: mockClient);
      final results = await apiService.searchMedicinesFromApi('panadol');
      expect(results.length, 1);
      expect(results.first.name, 'PANADOL EXTRA 24 F.C.TABS.');
      expect(results.first.genericName, 'PARACETAMOL + CAFFEINE');
      expect(results.first.price, 64.5);
      expect(results.first.priceVerified, true);
      expect(results.first.stockVerified, false);
      expect(results.first.availableQuantity, 0);
      expect(results.first.canPurchase, false);
      expect(results.first.unitDescription, 'أقراص أو كبسولات');

      final refreshed = await apiService.applyOfficialPrices([medicine]);
      expect(refreshed.single.price, 64.5);
      expect(refreshed.single.priceVerified, true);

      final unmatched = medicine.copyWith(name: 'Unknown Medicine');
      final withoutOfficialPrice = await apiService.applyOfficialPrices([
        unmatched,
      ]);
      expect(withoutOfficialPrice.single.price, 0);
      expect(withoutOfficialPrice.single.priceVerified, false);

      await apiService.searchMedicinesFromApi('caffeine');
      expect(requestCount, 1);
    },
  );

  testWidgets(
    'Paymob wallet creates no order until the backend confirms payment',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 1000 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final repo = FirebaseCustomerOrderRepository(
        customerIdOverride: 'paid_user_1',
        enableFirestoreSync: false,
        seedDemoData: true,
      );
      final ordersCubit = CustomerOrdersCubit(repository: repo);
      await ordersCubit.loadInitialData();
      final initialOrderCount = ordersCubit.state.orders.length;

      final cartCubit = CustomerCartCubit();
      cartCubit.addToCart(medicine, pharmacy);
      final paymentService = FakePaymobService();

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await paymentService.dispose();
        await ordersCubit.close();
        await cartCubit.close();
        repo.dispose();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cartCubit),
            BlocProvider.value(value: ordersCubit),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: CustomerCartScreen(paymentService: paymentService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Persistent Bottom Nav Bar is present
      expect(find.byType(CustomerBottomNavBar), findsOneWidget);
      expect(find.text('الصيدليات'), findsOneWidget);
      expect(find.text('حسابي'), findsOneWidget);

      // Select Paymob mobile wallets, including Vodafone Cash.
      const walletOption = 'محفظة إلكترونية (Paymob / Vodafone Cash)';
      await tester.ensureVisible(find.text(walletOption));
      await tester.pumpAndSettle();
      await tester.tap(find.text(walletOption));
      await tester.pumpAndSettle();

      // Tap checkout -> opens Vodafone Cash gateway sheet
      await tester.tap(find.textContaining('تأكيد وإرسال الطلب'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('الدفع بالمحفظة عبر Paymob'), findsOneWidget);

      final fields = find.byType(TextFormField);
      expect(fields, findsOneWidget);
      await tester.ensureVisible(fields.first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(fields.first, '01012345678');
      final continueButton = find.textContaining('المتابعة إلى Paymob');
      await tester.ensureVisible(continueButton);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(continueButton);
      await tester.pump(const Duration(milliseconds: 100));
      expect(paymentService.openedCheckoutUrl, 'https://paymob.test/checkout');
      expect(ordersCubit.state.orders.length, initialOrderCount);
      expect(cartCubit.state.isEmpty, false);

      // Only a trusted backend payment-session update may complete checkout.
      paymentService.confirmPayment();
      await tester.pumpAndSettle();
      expect(cartCubit.state.isEmpty, true);
      expect(ordersCubit.state.orders.length, initialOrderCount);
    },
  );
}
