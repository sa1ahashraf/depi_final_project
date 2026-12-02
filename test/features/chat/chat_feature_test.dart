import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/chat/data/datasources/firestore_chat_data_source.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:depi_final_project/features/chat/data/repositories/chat_repository.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_cubit.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10);
  final customer = _user('customer-1', UserRole.customer, now);
  final pharmacyUser = _user('pharmacy-1', UserRole.pharmacy, now);
  final conversation = ChatModel(
    id: 'chat-1',
    customerId: customer.id,
    pharmacyId: pharmacyUser.id,
    customerName: 'مريم',
    pharmacyName: 'صيدلية النور',
    lastMessage: 'تم استلام الرسالة',
    customerUnreadCount: 2,
    pharmacyUnreadCount: 1,
  );
  final order = ChatOrderSummary(
    activeOrderId: 'order-12345678',
    activeOrderAt: now,
    medicineNames: const ['Panadol Extra'],
  );

  test('chat IDs are deterministic and unambiguous for a participant pair', () {
    final first = FirestoreChatDataSource.chatIdForPair('ab_c', 'd');
    final second = FirestoreChatDataSource.chatIdForPair('ab', 'c_d');

    expect(first, isNot(second));
    expect(first, FirestoreChatDataSource.chatIdForPair('ab_c', 'd'));
  });

  test(
    'conversation filters and search use role, unread, orders, and medicine',
    () {
      final state = ChatState(
        currentUser: customer,
        conversations: [conversation],
        orderSummaries: {'chat-1': order},
      );

      expect(state.visibleConversations, [conversation]);

      final medicineSearch = state.copyWith(searchQuery: 'panadol');
      expect(medicineSearch.visibleConversations, [conversation]);

      final unread = state.copyWith(filter: ChatFilter.unread);
      expect(unread.unreadConversationCount, 1);
      expect(unread.visibleConversations, [conversation]);

      final activeOrders = state.copyWith(filter: ChatFilter.activeOrders);
      expect(activeOrders.activeOrderConversationCount, 1);
      expect(activeOrders.visibleConversations, [conversation]);

      final pharmacyPerspective = ChatState(
        currentUser: pharmacyUser,
        conversations: [conversation],
        orderSummaries: {'chat-1': order},
        searchQuery: 'مريم',
      );
      expect(pharmacyPerspective.visibleConversations, [conversation]);
    },
  );

  test('only customer accounts can start a conversation', () async {
    final repository = _FakeChatRepository(
      user: pharmacyUser,
      conversation: conversation,
    );
    final cubit = ChatCubit(repository: repository);
    addTearDown(cubit.close);

    await expectLater(
      cubit.startOrGetConversation(pharmacyUser.id),
      throwsA(isA<ChatException>()),
    );
    expect(repository.startConversationCalls, 0);
  });

  test('send failure is exposed as an error state', () async {
    final repository = _FakeChatRepository(
      user: customer,
      conversation: conversation,
      failSending: true,
    );
    final cubit = ChatCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.openConversation(conversation.id);
    await Future<void>.delayed(Duration.zero);

    expect(await cubit.sendMessage('مرحبا'), isFalse);
    expect(cubit.state.sendErrorMessage, 'تعذر إرسال الرسالة');
  });

  test('closing chat details clears active message state', () async {
    final repository = _FakeChatRepository(
      user: customer,
      conversation: conversation,
    );
    final cubit = ChatCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.openConversation(conversation.id);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.activeConversation, conversation);

    await cubit.closeConversation();

    expect(cubit.state.activeConversation, isNull);
    expect(cubit.state.messages, isEmpty);
    expect(cubit.state.detailsStatus, ChatStatus.initial);
  });
}

UserModel _user(String id, UserRole role, DateTime now) => UserModel(
  id: id,
  name: role == UserRole.customer ? 'مريم' : 'صيدلية النور',
  email: '$id@example.com',
  phone: '01000000000',
  role: role,
  isActive: true,
  createdAt: now,
  updatedAt: now,
);

class _FakeChatRepository implements ChatRepository {
  final UserModel user;
  final ChatModel conversation;
  final bool failSending;
  int startConversationCalls = 0;

  _FakeChatRepository({
    required this.user,
    required this.conversation,
    this.failSending = false,
  });

  @override
  Future<UserModel> loadCurrentUser() async => user;

  @override
  Stream<List<ChatModel>> watchConversations(UserModel user) =>
      Stream.value([conversation]);

  @override
  Stream<Map<String, ChatOrderSummary>> watchOrderSummaries(UserModel user) =>
      Stream.value(const {});

  @override
  Future<ChatModel> startOrGetConversation(String pharmacyId) async {
    startConversationCalls++;
    return conversation;
  }

  @override
  Future<ChatModel> getConversation(String chatId) async => conversation;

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
  Future<void> sendMessage(String chatId, String text) async {
    if (failSending) throw const ChatException('تعذر إرسال الرسالة');
  }
}
