import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/theme/app_theme.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/auth_repository.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/cart/presentation/screens/customer_cart_screen.dart';
import 'package:depi_final_project/features/customer/orders/data/repositories/firebase_customer_order_repository.dart';
import 'package:depi_final_project/features/customer/orders/data/services/customer_order_service.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_review_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_review_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/presentation/screens/pharmacy_details_screen.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/presentation/screens/pharmacy_search_screen.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

import 'pharmacy_details/pharmacy_details_cubit_test.dart';
import 'pharmacy_search/pharmacy_search_cubit_test.dart';

class _FakeAuthRepository implements AuthRepository {
  UserModel? _user;
  bool signedOutCalled = false;

  _FakeAuthRepository({UserModel? initialUser}) : _user = initialUser;

  @override
  String? get currentDisplayName => _user?.name;

  @override
  String? get currentEmail => _user?.email;

  @override
  UserModel? get currentUser => _user;

  @override
  String? get currentUserId => _user?.id;

  @override
  Future<UserModel?> fetchCurrentUserProfile() async => _user;

  @override
  Future<PharmacyApprovalInfo> fetchPharmacyApproval() {
    throw UnimplementedError();
  }

  @override
  Future<AuthDestination> registerCustomer({
    required String email,
    required String phone,
    required String password,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<AuthDestination> registerPharmacy(RegisterPharmacyParams params) {
    throw UnimplementedError();
  }

  @override
  Future<bool> reloadAndCheckEmailVerified() async => true;

  @override
  Future<AuthDestination> resolveSession() async => _user != null
      ? AuthDestination.customerHome
      : AuthDestination.unauthenticated;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AuthDestination> signIn({
    required String email,
    required String password,
  }) async => AuthDestination.customerHome;

  @override
  Future<void> signOut() async {
    signedOutCalled = true;
    _user = null;
  }
}

class _FakeCheckoutService extends CustomerOrderService {
  int? expectedAmountCents;
  List<Map<String, Object?>>? items;
  Map<String, Object?>? deliveryAddress;

  @override
  Future<List<String>> submitCashOnDeliveryRequests({
    required int expectedAmountCents,
    required List<Map<String, Object?>> items,
    required Map<String, Object?> deliveryAddress,
    required double deliveryFeePerPharmacy,
  }) async {
    this.expectedAmountCents = expectedAmountCents;
    this.items = items;
    this.deliveryAddress = deliveryAddress;
    return ['server-created-order'];
  }
}

class _EmptyPharmacyReviewRepository implements PharmacyReviewRepository {
  @override
  Stream<List<PharmacyReviewModel>> watchReviews(String pharmacyId) =>
      Stream.value(const []);

  @override
  Stream<bool> watchReviewForOrder({
    required String pharmacyId,
    required String orderId,
  }) => Stream.value(false);

  @override
  Future<void> submitReview({
    required String orderId,
    required int rating,
    required String comment,
  }) async {}
}

void main() {
  final now = DateTime(2026, 12, 1, 12, 0);
  final customerUser = UserModel(
    id: 'auth_uid_999',
    name: 'محمد شعيب',
    email: 'muhammad@gmail.com',
    phone: '01012345678',
    role: UserRole.customer,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );

  final pharmacy = PharmacyDetailModel(
    id: 'pharmacy_al_nour',
    name: 'صيدلية النور',
    address: 'شارع النصر، المعادي',
    rating: 4.8,
    distanceKm: 0.8,
    isOpen: true,
    isVerified: true,
    deliveryTime: '20-30 دقيقة',
    paymentMethods: const ['دفع عند الاستلام'],
    createdAt: now,
    updatedAt: now,
  );

  final medicine = PharmacyInventoryItemModel(
    id: 'pharmacy_al_nour_inv_1',
    pharmacyId: 'pharmacy_al_nour',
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

  Widget buildRoutedApp({
    required AuthCubit authCubit,
    required CustomerCartCubit cartCubit,
    required CustomerOrdersCubit ordersCubit,
    required Widget homeScreen,
  }) {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => homeScreen),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('LOGIN_SCREEN_MARKER'))),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: authCubit),
        BlocProvider.value(value: cartCubit),
        BlocProvider.value(value: ordersCubit),
      ],
      child: MaterialApp.router(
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
        routerConfig: router,
      ),
    );
  }

  testWidgets(
    'PharmacySearchScreen shows authenticated user greeting and signs out cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 1000 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final authRepo = _FakeAuthRepository(initialUser: customerUser);
      final authCubit = AuthCubit(repository: authRepo);
      await authCubit.checkSession();

      final ordersRepo = FirebaseCustomerOrderRepository(
        enableFirestoreSync: false,
        seedDemoData: false,
      );
      final ordersCubit = CustomerOrdersCubit(repository: ordersRepo);
      await ordersCubit.syncWithCustomer(customerUser.id);
      final cartCubit = CustomerCartCubit();
      cartCubit.addToCart(medicine, pharmacy);
      final mockSearchRepo = MockPharmacySearchRepository();
      final mockDetailsRepo = MockPharmacyDetailsRepository();

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await authCubit.close();
        await ordersCubit.close();
        await cartCubit.close();
        ordersRepo.dispose();
        mockDetailsRepo.dispose();
      });

      await tester.pumpWidget(
        buildRoutedApp(
          authCubit: authCubit,
          cartCubit: cartCubit,
          ordersCubit: ordersCubit,
          homeScreen: PharmacySearchScreen(
            repository: mockSearchRepo,
            pharmacyDetailsRepository: mockDetailsRepo,
            medicineApiService: _localMedicineApiService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('مرحباً، محمد شعيب'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.account_circle_outlined));
      await tester.pumpAndSettle();

      expect(find.text('muhammad@gmail.com'), findsOneWidget);
      expect(find.text('تسجيل الخروج'), findsOneWidget);

      await tester.tap(find.text('تسجيل الخروج'));
      await tester.pumpAndSettle();

      // Confirm sign-out dialog
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();

      expect(authRepo.signedOutCalled, true);
      expect(cartCubit.state.isEmpty, true);
      expect(find.text('LOGIN_SCREEN_MARKER'), findsOneWidget);
    },
  );

  testWidgets(
    'PharmacyDetailsScreen blocks unauthenticated add-to-cart and routes to login',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 1100 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final authRepo = _FakeAuthRepository(initialUser: null);
      final authCubit = AuthCubit(repository: authRepo);
      final ordersRepo = FirebaseCustomerOrderRepository(
        enableFirestoreSync: false,
        seedDemoData: false,
      );
      final ordersCubit = CustomerOrdersCubit(repository: ordersRepo);
      final cartCubit = CustomerCartCubit();
      final mockDetailsRepo = MockPharmacyDetailsRepository();

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await authCubit.close();
        await ordersCubit.close();
        await cartCubit.close();
        ordersRepo.dispose();
        mockDetailsRepo.dispose();
      });

      await tester.pumpWidget(
        buildRoutedApp(
          authCubit: authCubit,
          cartCubit: cartCubit,
          ordersCubit: ordersCubit,
          homeScreen: PharmacyDetailsScreen(
            pharmacyId: 'pharmacy_al_nour',
            repository: mockDetailsRepo,
            reviewRepository: _EmptyPharmacyReviewRepository(),
            medicineApiService: _localMedicineApiService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();

      expect(cartCubit.state.isEmpty, true);
      expect(find.text('LOGIN_SCREEN_MARKER'), findsOneWidget);
    },
  );

  testWidgets(
    'CustomerCartScreen uses auth profile and submits order requests',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 1000 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final authRepo = _FakeAuthRepository(initialUser: customerUser);
      final authCubit = AuthCubit(repository: authRepo);
      await authCubit.checkSession();

      final ordersRepo = FirebaseCustomerOrderRepository(
        enableFirestoreSync: false,
        seedDemoData: false,
      );
      final ordersCubit = CustomerOrdersCubit(repository: ordersRepo);
      await ordersCubit.syncWithCustomer(customerUser.id);

      final cartCubit = CustomerCartCubit();
      cartCubit.addToCart(medicine, pharmacy);
      final checkoutService = _FakeCheckoutService();

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await authCubit.close();
        await ordersCubit.close();
        await cartCubit.close();
        ordersRepo.dispose();
      });

      await tester.pumpWidget(
        buildRoutedApp(
          authCubit: authCubit,
          cartCubit: cartCubit,
          ordersCubit: ordersCubit,
          homeScreen: CustomerCartScreen(orderService: checkoutService),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('صاحب الطلب: محمد شعيب'), findsOneWidget);
      expect(find.text('muhammad@gmail.com'), findsOneWidget);
      expect(find.text('هاتف الحساب: 01012345678'), findsOneWidget);
      expect(find.text('حساب موثق'), findsOneWidget);

      // Open add address sheet and verify phone is pre-filled from Auth user
      await tester.tap(find.text('إضافة عنوان'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, '01012345678'), findsOneWidget);

      // Fill address line and save
      await tester.enterText(
        find.widgetWithText(TextFormField, ''),
        'شارع 9، عمارة 10، المعادي',
      );
      await tester.tap(find.text('حفظ واستخدام هذا العنوان'));
      await tester.pumpAndSettle();

      // Submit order
      await tester.tap(find.textContaining('تأكيد وإرسال الطلب'));
      await tester.pumpAndSettle();

      expect(checkoutService.expectedAmountCents, 6000);
      expect(checkoutService.items, hasLength(1));
      expect(checkoutService.items!.single['inventoryId'], medicine.id);
      expect(checkoutService.items!.single['pharmacyId'], pharmacy.id);
      expect(checkoutService.items!.single['medicineName'], medicine.name);
      expect(checkoutService.items!.single['unitPrice'], medicine.price);
      expect(checkoutService.items!.single.containsKey('customerId'), isFalse);
      expect(
        checkoutService.deliveryAddress!['address'],
        'شارع 9، عمارة 10، المعادي',
      );
      expect(ordersCubit.state.lastCreatedOrders, isEmpty);
    },
  );

  testWidgets(
    'CustomerCartScreen blocks unauthenticated checkout and shows login card',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 1000 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final authRepo = _FakeAuthRepository(initialUser: null);
      final authCubit = AuthCubit(repository: authRepo);
      final ordersRepo = FirebaseCustomerOrderRepository(
        enableFirestoreSync: false,
        seedDemoData: false,
      );
      final ordersCubit = CustomerOrdersCubit(repository: ordersRepo);
      final cartCubit = CustomerCartCubit();
      cartCubit.addToCart(medicine, pharmacy);

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await authCubit.close();
        await ordersCubit.close();
        await cartCubit.close();
        ordersRepo.dispose();
      });

      await tester.pumpWidget(
        buildRoutedApp(
          authCubit: authCubit,
          cartCubit: cartCubit,
          ordersCubit: ordersCubit,
          homeScreen: const CustomerCartScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('يجب تسجيل الدخول لحفظ عنوان التوصيل وإتمام الطلب.'),
        findsOneWidget,
      );
      expect(find.text('سجّل الدخول لإتمام الطلب'), findsOneWidget);

      await tester.tap(find.text('سجّل الدخول لإتمام الطلب'));
      await tester.pumpAndSettle();

      expect(find.text('LOGIN_SCREEN_MARKER'), findsOneWidget);
    },
  );
}

MedicineApiService _localMedicineApiService() {
  final catalog = generate120Medicines()
      .map(
        (item) => {
          'commercial_name_en': '${item.name} ${item.unitDescription}',
          'price_egp': item.price,
        },
      )
      .toList();
  return MedicineApiService(
    client: MockClient(
      (_) async => http.Response.bytes(utf8.encode(jsonEncode(catalog)), 200),
    ),
  );
}
