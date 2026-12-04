import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/order_item_model.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/core/theme/app_theme.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:depi_final_project/features/chat/data/repositories/chat_repository.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_order_history_screen.dart';
import 'package:depi_final_project/features/pharmacy/presentation/screens/pharmacy_shell_screen.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pharmacy_dashboard_cubit_test.dart';

void main() {
  final now = DateTime.now();

  Widget wrapWithApp(
    PharmacyDashboardCubit cubit,
    Widget child, {
    ChatCubit? chatCubit,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        if (chatCubit != null) BlocProvider.value(value: chatCubit),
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
        home: child,
      ),
    );
  }

  FakePharmacyRepository createSeededRepo() {
    return FakePharmacyRepository(
      pharmacy: PharmacyDetailModel(
        id: 'pharm_1',
        name: 'صيدلية النور',
        phone: '01011223344',
        email: 'nour@pharmacy.test',
        address: 'المعادي، القاهرة',
        isOpen: true,
        approvalStatus: PharmacyStatus.approved,
        createdAt: now,
        updatedAt: now,
      ),
      orders: [
        OrderModel(
          id: 'ORD-004829',
          customerId: 'cust_1',
          pharmacyId: 'pharm_1',
          items: const [
            OrderItemModel(
              medicineId: 'med_1',
              medicineName: 'Panadol Extra',
              strength: '24 قرص',
              quantity: 1,
              unitPrice: 45.0,
              subtotal: 45.0,
            ),
            OrderItemModel(
              medicineId: 'med_2',
              medicineName: 'Antinal Capsules',
              strength: '20 كبسولة',
              quantity: 1,
              unitPrice: 31.0,
              subtotal: 31.0,
            ),
          ],
          totalPrice: 91.0,
          deliveryFee: 15.0,
          deliveryAddress: const {
            'label': 'المنزل',
            'address': 'شارع 9، عمارة 12، الدور الرابع',
            'phone': '01098765432',
          },
          status: OrderStatus.pending,
          paymentMethod: 'cash_on_delivery',
          paymentStatus: 'unpaid',
          createdAt: now.subtract(const Duration(minutes: 12)),
          updatedAt: now.subtract(const Duration(minutes: 12)),
        ),
        OrderModel(
          id: 'ORD-004801',
          customerId: 'cust_2',
          pharmacyId: 'pharm_1',
          items: const [
            OrderItemModel(
              medicineId: 'med_1',
              medicineName: 'Panadol Extra',
              strength: '24 قرص',
              quantity: 2,
              unitPrice: 45.0,
              subtotal: 90.0,
            ),
          ],
          totalPrice: 105.0,
          deliveryFee: 15.0,
          deliveryAddress: const {
            'label': 'العمل',
            'address': 'ميدان الجزائر، المعادي',
            'phone': '01123456789',
          },
          status: OrderStatus.completed,
          paymentMethod: 'paymob_card',
          paymentStatus: 'paid',
          createdAt: now.subtract(const Duration(days: 1)),
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
      ],
      inventory: [
        PharmacyInventoryItemModel(
          id: 'inv_1',
          pharmacyId: 'pharm_1',
          medicineId: 'med_1',
          name: 'Panadol Extra',
          genericName: 'Paracetamol',
          description: 'GSK',
          category: 'مسكنات وحرارة',
          price: 45.0,
          priceVerified: true,
          quantity: 20,
          stockVerified: true,
          unitDescription: '24 قرص',
          form: MedicineForm.tablet,
          isAvailable: true,
          publicVisible: true,
          updatedAt: now,
        ),
        PharmacyInventoryItemModel(
          id: 'inv_2',
          pharmacyId: 'pharm_1',
          medicineId: 'med_2',
          name: 'Antinal Capsules',
          genericName: 'Nifuroxazide',
          description: 'Amoun',
          category: 'أدوية الجهاز الهضمي',
          price: 31.0,
          priceVerified: true,
          quantity: 3,
          stockVerified: true,
          unitDescription: '20 كبسولة',
          form: MedicineForm.capsule,
          isAvailable: true,
          publicVisible: true,
          updatedAt: now,
        ),
      ],
    );
  }

  testWidgets(
    'PharmacyShellScreen renders dashboard KPIs, incoming orders, and accepts an order',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430 * 2.0, 950 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final repo = createSeededRepo();
      final cubit = PharmacyDashboardCubit(repository: repo);
      final chatCubit = ChatCubit(repository: _FakeChatRepository(now));
      await cubit.syncWithPharmacy('pharm_1');

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await repo.dispose();
        await chatCubit.close();
        await cubit.close();
      });

      await tester.pumpWidget(
        wrapWithApp(cubit, const PharmacyShellScreen(), chatCubit: chatCubit),
      );
      await tester.pumpAndSettle();

      // Header + KPI stats + Segmented toggle
      expect(find.text('صيدلية النور'), findsOneWidget);
      expect(find.text('تستقبل طلبات'), findsOneWidget);
      expect(find.text('طلبات اليوم'), findsOneWidget);
      expect(find.text('بانتظار الإرسال'), findsOneWidget);
      expect(find.text('نواقص أدوية'), findsOneWidget);
      expect(find.text('الطلبات الواردة (1)'), findsOneWidget);
      expect(find.text('المخزون والكتالوج'), findsOneWidget);

      // Incoming order card with low-stock warning
      expect(find.textContaining('004829'), findsOneWidget);
      expect(
        find.textContaining('دواء مطلوب قرب يخلص: Antinal Capsules'),
        findsOneWidget,
      );
      expect(find.text('قبول الطلب'), findsOneWidget);
      expect(find.text('رفض الطلب'), findsOneWidget);

      // Accept order transitions status to accepted and updates button label
      await tester.ensureVisible(find.text('قبول الطلب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('قبول الطلب'));
      await tester.pumpAndSettle();

      expect(find.text('بدء التحضير'), findsOneWidget);
    },
  );

  testWidgets(
    'Pharmacy can reject a pending COD order with a required reason',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430 * 2.0, 950 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final repo = createSeededRepo();
      final cubit = PharmacyDashboardCubit(repository: repo);
      await cubit.syncWithPharmacy('pharm_1');

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await repo.dispose();
        await cubit.close();
      });

      await tester.pumpWidget(wrapWithApp(cubit, const PharmacyShellScreen()));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('رفض الطلب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('رفض الطلب'));
      await tester.pumpAndSettle();

      expect(find.textContaining('رفض الطلب #004829'), findsOneWidget);
      await tester.tap(find.text('الدواء غير متوفر حالياً'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد الرفض'));
      await tester.pumpAndSettle();

      expect(
        cubit.state.orders.firstWhere((o) => o.id == 'ORD-004829').status,
        OrderStatus.rejected,
      );
      expect(
        cubit.state.orders
            .firstWhere((o) => o.id == 'ORD-004829')
            .rejectionReason,
        'الدواء غير متوفر حالياً',
      );
    },
  );

  testWidgets(
    'Pharmacy inventory tab displays items, filters low stock, and opens add sheet',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430 * 2.0, 950 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final repo = createSeededRepo();
      final cubit = PharmacyDashboardCubit(repository: repo);
      await cubit.syncWithPharmacy('pharm_1');

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await repo.dispose();
        await cubit.close();
      });

      await tester.pumpWidget(wrapWithApp(cubit, const PharmacyShellScreen()));
      await tester.pumpAndSettle();

      // Switch to Inventory tab
      await tester.tap(find.text('المخزون والكتالوج'));
      await tester.pumpAndSettle();

      expect(find.text('Panadol Extra'), findsOneWidget);
      expect(find.text('Antinal Capsules'), findsOneWidget);
      expect(find.text('إضافة دواء'), findsOneWidget);

      // Tap Add Medicine button -> opens form sheet
      await tester.tap(find.text('إضافة دواء'));
      await tester.pumpAndSettle();
      expect(find.text('إضافة دواء للمخزون'), findsOneWidget);
    },
  );

  testWidgets(
    'PharmacyOrderHistoryScreen renders historical orders and filters',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430 * 2.0, 950 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      final repo = createSeededRepo();
      final cubit = PharmacyDashboardCubit(repository: repo);
      await cubit.syncWithPharmacy('pharm_1');

      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await repo.dispose();
        await cubit.close();
      });

      await tester.pumpWidget(
        wrapWithApp(cubit, const PharmacyOrderHistoryScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('سجل طلبات الصيدلية'), findsOneWidget);
      expect(find.textContaining('004801'), findsOneWidget);
      expect(find.text('تم التسليم'), findsOneWidget);
    },
  );
}

class _FakeChatRepository implements ChatRepository {
  final DateTime now;

  _FakeChatRepository(this.now);

  @override
  Future<UserModel> loadCurrentUser() async => UserModel(
    id: 'pharm_1',
    name: 'صيدلية النور',
    email: 'nour@pharmacy.test',
    phone: '01011223344',
    role: UserRole.pharmacy,
    isActive: true,
    createdAt: now,
    updatedAt: now,
  );

  @override
  Stream<List<ChatModel>> watchConversations(UserModel user) =>
      Stream.value(const []);

  @override
  Stream<Map<String, ChatOrderSummary>> watchOrderSummaries(UserModel user) =>
      Stream.value(const {});

  @override
  Future<ChatModel> startOrGetConversation(String pharmacyId) =>
      throw UnimplementedError();

  @override
  Future<ChatModel> getConversation(String chatId) =>
      throw UnimplementedError();

  @override
  Stream<List<ChatMessageModel>> watchMessages(String chatId) =>
      Stream.value(const []);

  @override
  Future<List<ChatMessageModel>> getOlderMessages({
    required String chatId,
    required DateTime before,
    required int limit,
  }) async => const [];

  @override
  Future<void> markMessagesRead(String chatId) async {}

  @override
  Future<void> sendMessage(String chatId, String text) async {}
}
