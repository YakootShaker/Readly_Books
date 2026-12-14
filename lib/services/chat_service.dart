import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/models/chat_message.dart';
import 'package:readly/services/app_logger.dart';

/// Snapshot wrapper for bounded Book Club chat messages.
class ChatMessagesSnapshot {
  const ChatMessagesSnapshot({
    required this.messages,
    required this.isFromCache,
    required this.hasPendingWrites,
  });

  final List<ChatMessage> messages;
  final bool isFromCache;
  final bool hasPendingWrites;
}

/// Real-time text-only Book Club chat service (`books/{workId}/messages`).
class ChatService {
  ChatService({
    FirebaseFirestore? firestore,
    AppLogger logger = const AppLogger(),
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _logger = logger;

  final FirebaseFirestore _db;
  final AppLogger _logger;

  Stream<ChatMessagesSnapshot> watchMessages(String workId) {
    return _db
        .collection('books')
        .doc(workId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(AppConfig.kChatMessagesLimit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final messages = snap.docs.map(ChatMessage.fromFirestore).toList();
      _logger.logFirestore(
        action: 'watchMessages',
        path: 'books/$workId/messages',
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
      return ChatMessagesSnapshot(
        messages: messages,
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
    });
  }

  Future<void> sendMessage(
    String workId, {
    required String authorId,
    required String authorName,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 500) {
      throw ArgumentError('Message must be 1..500 characters.');
    }

    await _db
        .collection('books')
        .doc(workId)
        .collection('messages')
        .add(<String, dynamic>{
      'authorId': authorId,
      'authorName': authorName.trim().isEmpty ? 'Reader' : authorName.trim(),
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
    _logger.logFirestore(
      action: 'sendMessage',
      path: 'books/$workId/messages',
    );
  }
}
