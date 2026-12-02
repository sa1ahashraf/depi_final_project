import 'package:equatable/equatable.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';

enum ChatStatus { initial, loading, loaded, error }

enum ChatFilter { all, unread, activeOrders }

class ChatState extends Equatable {
  final ChatStatus status;
  final ChatFilter filter;
  final UserModel? currentUser;
  final List<ChatModel> conversations;
  final Map<String, ChatOrderSummary> orderSummaries;
  final String searchQuery;
  final String? errorMessage;
  final String? orderErrorMessage;
  final ChatModel? activeConversation;
  final List<ChatMessageModel> messages;
  final ChatStatus detailsStatus;
  final String? detailsErrorMessage;
  final String? sendErrorMessage;
  final bool isSending;
  final bool isLoadingOlderMessages;
  final bool hasOlderMessages;

  const ChatState({
    this.status = ChatStatus.initial,
    this.filter = ChatFilter.all,
    this.currentUser,
    this.conversations = const [],
    this.orderSummaries = const {},
    this.searchQuery = '',
    this.errorMessage,
    this.orderErrorMessage,
    this.activeConversation,
    this.messages = const [],
    this.detailsStatus = ChatStatus.initial,
    this.detailsErrorMessage,
    this.sendErrorMessage,
    this.isSending = false,
    this.isLoadingOlderMessages = false,
    this.hasOlderMessages = false,
  });

  UserRole? get role => currentUser?.role;

  List<ChatModel> get visibleConversations {
    final currentRole = role;
    if (currentRole == null) return const [];
    return conversations.where((chat) {
      final order = orderSummaries[chat.id];
      final matchesFilter = switch (filter) {
        ChatFilter.all => true,
        ChatFilter.unread => chat.unreadCountFor(currentRole) > 0,
        ChatFilter.activeOrders => order?.hasActiveOrder ?? false,
      };
      return matchesFilter &&
          (chat.matchesSearch(
                searchQuery,
                currentRole,
                orderReference: order?.orderReference,
              ) ||
              (order?.matchesMedicineSearch(searchQuery) ?? false));
    }).toList();
  }

  int get unreadConversationCount {
    final currentRole = role;
    if (currentRole == null) return 0;
    return conversations
        .where((chat) => chat.unreadCountFor(currentRole) > 0)
        .length;
  }

  int get activeOrderConversationCount => conversations
      .where((chat) => orderSummaries[chat.id]?.hasActiveOrder ?? false)
      .length;

  ChatState copyWith({
    ChatStatus? status,
    ChatFilter? filter,
    UserModel? currentUser,
    List<ChatModel>? conversations,
    Map<String, ChatOrderSummary>? orderSummaries,
    String? searchQuery,
    String? errorMessage,
    String? orderErrorMessage,
    ChatModel? activeConversation,
    List<ChatMessageModel>? messages,
    ChatStatus? detailsStatus,
    String? detailsErrorMessage,
    String? sendErrorMessage,
    bool? isSending,
    bool? isLoadingOlderMessages,
    bool? hasOlderMessages,
    bool clearError = false,
    bool clearOrderError = false,
    bool clearActiveConversation = false,
    bool clearDetailsError = false,
    bool clearSendError = false,
  }) {
    return ChatState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      currentUser: currentUser ?? this.currentUser,
      conversations: conversations ?? this.conversations,
      orderSummaries: orderSummaries ?? this.orderSummaries,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      orderErrorMessage: clearOrderError
          ? null
          : (orderErrorMessage ?? this.orderErrorMessage),
      activeConversation: clearActiveConversation
          ? null
          : (activeConversation ?? this.activeConversation),
      messages: messages ?? this.messages,
      detailsStatus: detailsStatus ?? this.detailsStatus,
      detailsErrorMessage: clearDetailsError
          ? null
          : (detailsErrorMessage ?? this.detailsErrorMessage),
      sendErrorMessage: clearSendError
          ? null
          : (sendErrorMessage ?? this.sendErrorMessage),
      isSending: isSending ?? this.isSending,
      isLoadingOlderMessages:
          isLoadingOlderMessages ?? this.isLoadingOlderMessages,
      hasOlderMessages: hasOlderMessages ?? this.hasOlderMessages,
    );
  }

  @override
  List<Object?> get props => [
    status,
    filter,
    currentUser,
    conversations,
    orderSummaries,
    searchQuery,
    errorMessage,
    orderErrorMessage,
    activeConversation,
    messages,
    detailsStatus,
    detailsErrorMessage,
    sendErrorMessage,
    isSending,
    isLoadingOlderMessages,
    hasOlderMessages,
  ];
}
