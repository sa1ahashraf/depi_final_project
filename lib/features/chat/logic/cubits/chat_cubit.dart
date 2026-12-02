import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/chat/data/datasources/firestore_chat_data_source.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:depi_final_project/features/chat/data/repositories/chat_repository.dart';
import 'package:depi_final_project/features/chat/logic/cubits/chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  final ChatRepository repository;
  StreamSubscription<List<ChatModel>>? _conversationsSubscription;
  StreamSubscription<Map<String, ChatOrderSummary>>? _ordersSubscription;
  StreamSubscription<List<ChatMessageModel>>? _messagesSubscription;
  List<ChatMessageModel> _liveMessages = [];
  final List<ChatMessageModel> _olderMessages = [];
  bool _olderMessagesAvailable = false;
  bool _markReadInProgress = false;

  ChatCubit({required this.repository}) : super(const ChatState());

  Future<void> loadConversations({bool refresh = false}) async {
    if (!refresh && _conversationsSubscription != null) return;

    await _conversationsSubscription?.cancel();
    _conversationsSubscription = null;
    await _ordersSubscription?.cancel();
    _ordersSubscription = null;
    await _messagesSubscription?.cancel();
    _messagesSubscription = null;
    _liveMessages = [];
    _olderMessages.clear();
    _olderMessagesAvailable = false;
    emit(
      state.copyWith(
        status: ChatStatus.loading,
        conversations: const [],
        orderSummaries: const {},
        messages: const [],
        detailsStatus: ChatStatus.initial,
        clearActiveConversation: true,
        clearError: true,
        clearOrderError: true,
        clearDetailsError: true,
        clearSendError: true,
      ),
    );

    try {
      final user = await repository.loadCurrentUser();
      emit(state.copyWith(currentUser: user));
      await _watchOrderSummaries(user);
      _conversationsSubscription = repository
          .watchConversations(user)
          .listen(
            (conversations) {
              emit(
                state.copyWith(
                  status: ChatStatus.loaded,
                  conversations: conversations,
                  clearError: true,
                ),
              );
            },
            onError: (Object error) {
              emit(
                state.copyWith(
                  status: ChatStatus.error,
                  errorMessage: _errorMessage(error),
                ),
              );
            },
          );
    } catch (error) {
      emit(
        state.copyWith(
          status: ChatStatus.error,
          errorMessage: _errorMessage(error),
        ),
      );
    }
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void selectFilter(ChatFilter filter) {
    emit(state.copyWith(filter: filter));
  }

  Future<ChatModel> startOrGetConversation(String pharmacyId) async {
    final user = await repository.loadCurrentUser();
    if (user.role != UserRole.customer) {
      throw const ChatException('بدء المحادثة متاح لحسابات العملاء فقط');
    }
    emit(state.copyWith(currentUser: user));
    return repository.startOrGetConversation(pharmacyId);
  }

  Future<void> openConversation(String chatId) async {
    await _messagesSubscription?.cancel();
    _olderMessages.clear();
    _liveMessages = [];
    _olderMessagesAvailable = false;
    emit(
      state.copyWith(
        detailsStatus: ChatStatus.loading,
        clearDetailsError: true,
        clearSendError: true,
        clearActiveConversation: true,
        messages: const [],
        hasOlderMessages: false,
      ),
    );

    try {
      final user = await repository.loadCurrentUser();
      final conversation = await repository.getConversation(chatId);
      emit(state.copyWith(currentUser: user, activeConversation: conversation));
      await _watchOrderSummaries(user);
      _messagesSubscription = repository
          .watchMessages(chatId)
          .listen(
            (messages) {
              _liveMessages = messages;
              _olderMessagesAvailable = messages.length >= 50;
              final allMessages = _combineMessages();
              emit(
                state.copyWith(
                  detailsStatus: ChatStatus.loaded,
                  activeConversation: conversation,
                  messages: allMessages,
                  hasOlderMessages: _olderMessagesAvailable,
                  clearDetailsError: true,
                ),
              );
              if (messages.any(
                (message) => message.senderId != user.id && !message.isRead,
              )) {
                unawaited(_markMessagesRead(chatId));
              }
            },
            onError: (Object error) {
              emit(
                state.copyWith(
                  detailsStatus: ChatStatus.error,
                  detailsErrorMessage: _errorMessage(error),
                ),
              );
            },
          );
      await _markMessagesRead(chatId);
    } catch (error) {
      emit(
        state.copyWith(
          detailsStatus: ChatStatus.error,
          detailsErrorMessage: _errorMessage(error),
        ),
      );
    }
  }

  Future<void> closeConversation() async {
    await _messagesSubscription?.cancel();
    _messagesSubscription = null;
    _liveMessages = [];
    _olderMessages.clear();
    _olderMessagesAvailable = false;
    if (isClosed) return;
    emit(
      state.copyWith(
        detailsStatus: ChatStatus.initial,
        messages: const [],
        hasOlderMessages: false,
        clearActiveConversation: true,
        clearDetailsError: true,
        clearSendError: true,
      ),
    );
  }

  Future<void> _watchOrderSummaries(UserModel user) async {
    await _ordersSubscription?.cancel();
    _ordersSubscription = repository
        .watchOrderSummaries(user)
        .listen(
          (summaries) {
            emit(
              state.copyWith(orderSummaries: summaries, clearOrderError: true),
            );
          },
          onError: (Object error) {
            emit(state.copyWith(orderErrorMessage: _errorMessage(error)));
          },
        );
  }

  Future<void> loadOlderMessages() async {
    final chatId = state.activeConversation?.id;
    if (chatId == null ||
        !_olderMessagesAvailable ||
        state.isLoadingOlderMessages ||
        state.messages.isEmpty) {
      return;
    }
    final oldest = state.messages.last.createdAt;
    if (oldest == null) return;

    emit(state.copyWith(isLoadingOlderMessages: true));
    try {
      final older = await repository.getOlderMessages(
        chatId: chatId,
        before: oldest,
        limit: 50,
      );
      _olderMessages.addAll(older);
      _olderMessagesAvailable = older.length >= 50;
      emit(
        state.copyWith(
          messages: _combineMessages(),
          hasOlderMessages: _olderMessagesAvailable,
          isLoadingOlderMessages: false,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingOlderMessages: false,
          detailsErrorMessage: _errorMessage(error),
        ),
      );
    }
  }

  Future<bool> sendMessage(String text) async {
    final chatId = state.activeConversation?.id;
    if (chatId == null || state.isSending) return false;
    emit(state.copyWith(isSending: true, clearSendError: true));
    try {
      await repository.sendMessage(chatId, text);
      emit(state.copyWith(isSending: false));
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          sendErrorMessage: _errorMessage(error),
        ),
      );
      return false;
    }
  }

  Future<void> _markMessagesRead(String chatId) async {
    if (_markReadInProgress) return;
    _markReadInProgress = true;
    try {
      await repository.markMessagesRead(chatId);
    } catch (error) {
      emit(state.copyWith(detailsErrorMessage: _errorMessage(error)));
    } finally {
      _markReadInProgress = false;
    }
  }

  List<ChatMessageModel> _combineMessages() {
    final byId = <String, ChatMessageModel>{
      for (final message in _olderMessages) message.id: message,
      for (final message in _liveMessages) message.id: message,
    };
    final messages = byId.values.toList()
      ..sort((a, b) {
        final aDate = a.createdAt;
        final bDate = b.createdAt;
        if (aDate == null) return bDate == null ? 0 : 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
    return messages;
  }

  String _errorMessage(Object error) {
    if (error is ChatException) return error.message;
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => 'ليس لديك صلاحية الوصول إلى هذه المحادثة',
        'unavailable' || 'deadline-exceeded' || 'network-request-failed' =>
          'تعذر الاتصال بالخادم، تحقق من الإنترنت وحاول مرة أخرى',
        _ => 'تعذر تحميل المحادثات (${error.code})',
      };
    }
    return 'حدث خطأ غير متوقع أثناء تحميل المحادثات';
  }

  @override
  Future<void> close() async {
    await _conversationsSubscription?.cancel();
    await _ordersSubscription?.cancel();
    await _messagesSubscription?.cancel();
    return super.close();
  }
}
