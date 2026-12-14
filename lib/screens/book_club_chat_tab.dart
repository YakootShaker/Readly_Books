import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/chat_message.dart';
import 'package:readly/providers/auth_provider.dart';
import 'package:readly/providers/book_chat_provider.dart';
import 'package:readly/providers/shelves_provider.dart';
import 'package:readly/services/chat_service.dart';
import 'package:readly/widgets/offline_banner.dart';

/// Lazy text-only Book Club chat tab for a single normalized [workId].
class BookClubChatTab extends StatelessWidget {
  const BookClubChatTab({
    super.key,
    required this.workId,
  });

  final String workId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<BookChatProvider>(
      create: (_) => BookChatProvider(chatService: ChatService())
        ..startWatching(workId),
      child: const _BookClubChatBody(),
    );
  }
}

class _BookClubChatBody extends StatefulWidget {
  const _BookClubChatBody();

  @override
  State<_BookClubChatBody> createState() => _BookClubChatBodyState();
}

class _BookClubChatBodyState extends State<_BookClubChatBody>
    with AutomaticKeepAliveClientMixin {
  final _messageController = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final auth = context.read<AuthProvider>();
    final shelves = context.read<ShelvesProvider>();
    final chat = context.read<BookChatProvider>();
    final uid = auth.user?.uid;
    if (uid == null) return;

    final authorName =
        shelves.profile?.displayName ?? auth.user?.displayName ?? 'Reader';
    final text = _messageController.text;
    final ok = await chat.send(
      authorId: uid,
      authorName: authorName,
      text: text,
    );
    if (ok) {
      _messageController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final chat = context.watch<BookChatProvider>();
    final currentUid = context.select<AuthProvider, String?>((a) => a.user?.uid);

    return Column(
      children: <Widget>[
        if (chat.isFromCache || chat.hasPendingWrites)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: OfflineBanner(
              message: chat.hasPendingWrites
                  ? 'Sending queued offline messages when connected.'
                  : 'Showing cached Book Club messages.',
            ),
          ),
        if (chat.errorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              chat.errorMessage!,
              style: const TextStyle(fontSize: 12, color: AppTheme.errorRed),
            ),
          ),
        Expanded(
          child: chat.isLoading
              ? const Center(child: CircularProgressIndicator())
              : chat.messages.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No messages yet. Start the Book Club discussion!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: chat.messages.length,
                      itemBuilder: (context, index) {
                        final msg = chat.messages[index];
                        final isOwn =
                            currentUid != null && msg.authorId == currentUid;
                        return _ChatBubble(message: msg, isOwn: isOwn);
                      },
                    ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(top: BorderSide(color: AppTheme.border)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 1,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Message Book Club...',
                      counterText: '',
                      fillColor: AppTheme.background,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: chat.isSending ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: chat.isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.isOwn,
  });

  final ChatMessage message;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    final bg = isOwn ? AppTheme.primary : AppTheme.surface;
    final fg = isOwn ? Colors.white : AppTheme.textPrimary;
    final metaColor =
        isOwn ? Colors.white.withValues(alpha: 0.78) : AppTheme.textSecondary;

    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: isOwn ? null : Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              isOwn ? 'You' : message.authorName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: metaColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              message.text,
              style: TextStyle(fontSize: 14, color: fg),
            ),
            if (message.createdAt == null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                'Sending...',
                style: TextStyle(
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                  color: metaColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
