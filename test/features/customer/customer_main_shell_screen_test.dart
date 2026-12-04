import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:depi_final_project/features/chat/data/repositories/chat_repository.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/orders/data/repositories/firebase_customer_order_repository.dart';
import 'package:depi_final_project/features/customer/orders/logic/cubits/customer_orders_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/presentation/screens/customer_main_shell_screen.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home is the first tab and its search survives tab changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;

    final orderRepository = FirebaseCustomerOrderRepository(
      customerIdOverride: 'customer-test',
      enableFirestoreSync: false,
      seedDemoData: false,
    );

    final ordersCubit = CustomerOrdersCubit(repository: orderRepository)
      ..loadInitialData();

    final cartCubit = CustomerCartCubit();

    final chatCubit = ChatCubit(repository: _FakeChatRepository());

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();

      await chatCubit.close();
      await cartCubit.close();
      await ordersCubit.close();

      orderRepository.dispose();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cartCubit),
          BlocProvider.value(value: ordersCubit),
          BlocProvider.value(value: chatCubit),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CustomerMainShellScreen(
            pharmacySearchRepository: _FakePharmacySearchRepository(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Verify the main navigation bar.
    final navigationBarFinder = find.byKey(
      const Key('customer_main_navigation_bar'),
    );

    expect(navigationBarFinder, findsOneWidget);

    final navigationBar = tester.widget<BottomNavigationBar>(
      navigationBarFinder,
    );

    expect(navigationBar.currentIndex, 0);
    expect(navigationBar.items, hasLength(3));

    // 2. Verify home screen.
    expect(find.textContaining('الصيدليات المتاحة'), findsOneWidget);

    // 3. Find the search field.
    final searchField = find.byType(TextField).first;

    expect(searchField, findsOneWidget);

    // 4. Enter search text.
    await tester.enterText(searchField, 'Panadol');
    await tester.pump();

    // 5. Navigate to orders.
    await tester.tap(find.text('طلباتي').last);
    await tester.pumpAndSettle();

    expect(find.text('طلباتي وسجل الطلبات'), findsOneWidget);

    // 6. Navigate to conversations.
    await tester.tap(find.text('المحادثات').last);
    await tester.pumpAndSettle();

    expect(find.text('المحادثات الطبية'), findsOneWidget);

    // 7. Return to home.
    await tester.tap(find.text('الرئيسية').last);
    await tester.pumpAndSettle();

    // 8. Verify that search text is preserved.
    expect(tester.widget<TextField>(searchField).controller!.text, 'Panadol');
  });
}

class _FakePharmacySearchRepository implements PharmacySearchRepository {
  @override
  Stream<List<PharmacyDetailModel>> getPharmaciesStream(bounds) =>
      Stream.value(const []);

  @override
  Future<PharmacyDetailModel?> getPharmacyById(String pharmacyId) async => null;

  @override
  Stream<List<PharmacyInventoryItemModel>> getInventoryForPharmaciesStream(
    List<String> pharmacyIds,
  ) => Stream.value(const []);

  @override
  Future<List<PharmacyInventoryItemModel>> getInventoryForPharmacy(
    String pharmacyId,
  ) async => const [];
}

class _FakeChatRepository implements ChatRepository {
  final _user = UserModel(
    id: 'customer-test',
    name: 'عميل الاختبار',
    email: 'customer@example.com',
    phone: '01000000000',
    role: UserRole.customer,
    isActive: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  @override
  Future<UserModel> loadCurrentUser() async => _user;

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
