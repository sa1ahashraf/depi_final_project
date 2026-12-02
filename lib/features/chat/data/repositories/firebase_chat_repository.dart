import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/chat/data/datasources/firestore_chat_data_source.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:depi_final_project/features/chat/data/repositories/chat_repository.dart';

class FirebaseChatRepository implements ChatRepository {
  final FirestoreChatDataSource _dataSource;

  FirebaseChatRepository({FirestoreChatDataSource? dataSource})
    : _dataSource = dataSource ?? FirestoreChatDataSource();

  @override
  Future<UserModel> loadCurrentUser() => _dataSource.loadCurrentUser();

  @override
  Stream<List<ChatModel>> watchConversations(UserModel user) =>
      _dataSource.watchConversations(user);

  @override
  Stream<Map<String, ChatOrderSummary>> watchOrderSummaries(UserModel user) =>
      _dataSource.watchOrderSummaries(user);

  @override
  Future<ChatModel> startOrGetConversation(String pharmacyId) =>
      _dataSource.startOrGetConversation(pharmacyId);

  @override
  Future<ChatModel> getConversation(String chatId) =>
      _dataSource.getConversation(chatId);

  @override
  Stream<List<ChatMessageModel>> watchMessages(String chatId) =>
      _dataSource.watchMessages(chatId);

  @override
  Future<List<ChatMessageModel>> getOlderMessages({
    required String chatId,
    required DateTime before,
    required int limit,
  }) => _dataSource.getOlderMessages(
    chatId: chatId,
    before: before,
    limit: limit,
  );

  @override
  Future<void> markMessagesRead(String chatId) =>
      _dataSource.markMessagesRead(chatId);

  @override
  Future<void> sendMessage(String chatId, String text) =>
      _dataSource.sendMessage(chatId, text);
}
