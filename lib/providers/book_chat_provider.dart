import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:readly/models/chat_message.dart';
import 'package:readly/services/app_logger.dart';
import 'package:readly/services/chat_service.dart';

/// Lazy state controller for [BookClubChatTab], subscribed only on tab mount.
class BookChatProvider extends ChangeNotifier {
  BookChatProvider({
    required ChatService chatService,
    AppLogger logger = const AppLogger(),
  })  : _chatService = chatService,
        _logger = logger;

  final ChatService _chatService;
  final AppLogger _logger;

  StreamSubscription<ChatMessagesSnapshot>? _sub;
  String? _workId;
  List<ChatMessage> _messages = const <ChatMessage>[];
  bool _isLoading = true;
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  bool _isSending = false;
  DateTime? _lastSentAt;
  String? _errorMessage;

  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isFromCache => _isFromCache;
  bool get hasPendingWrites => _hasPendingWrites;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  void startWatching(String workId) {
    if (_workId == workId && _sub != null) return;
    _sub?.cancel();
    _workId = workId;
    _isLoading = true;
    _errorMessage = null;

    _sub = _chatService.watchMessages(workId).listen(
      (snapshot) {
        _messages = snapshot.messages;
        _isLoading = false;
        _isFromCache = snapshot.isFromCache;
        _hasPendingWrites = snapshot.hasPendingWrites;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object e, StackTrace st) {
        _logger.logUncaught(e, st);
        _isLoading = false;
        _errorMessage = 'Could not load chat messages.';
        notifyListeners();
      },
    );
  }

  Future<bool> send({
    required String authorId,
    required String authorName,
    required String text,
  }) async {
    final workId = _workId;
    final trimmed = text.trim();
    if (workId == null || trimmed.isEmpty || _isSending) return false;

    final now = DateTime.now();
    if (_lastSentAt != null &&
        now.difference(_lastSentAt!) < const Duration(seconds: 1)) {
      return false;
    }

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _chatService
          .sendMessage(
            workId,
            authorId: authorId,
            authorName: authorName,
            text: trimmed,
          )
          .timeout(const Duration(seconds: 2), onTimeout: () {
        // Queued locally by Firestore persistence when offline.
      });
      _lastSentAt = DateTime.now();
      return true;
    } catch (e, st) {
      _logger.logUncaught(e, st);
      _errorMessage = 'Could not send message. Please try again.';
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
