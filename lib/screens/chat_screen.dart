import 'package:material_ui/material_ui.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../widgets/message_bubble.dart';
import '../widgets/user_avatar.dart';

/// Real-time one-to-one chat screen supporting emoji reactions, message replies,
/// unread counter reset, and both mobile & embedded desktop layouts.
class ChatScreen extends StatefulWidget {
  static const String routeName = '/chat';

  final String currentUid;
  final UserModel peerUser;
  final bool embedded;
  final ChatService? chatService;

  const ChatScreen({
    super.key,
    required this.currentUid,
    required this.peerUser,
    this.embedded = false,
    this.chatService,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const List<String> _reactionEmojis = [
    '👍',
    '❤️',
    '😂',
    '😮',
    '😢',
    '🙏',
    '🔥',
  ];

  final _messageController = TextEditingController();
  final _focusNode = FocusNode();
  final _scrollController = ScrollController();
  late final ChatService _chatService;

  bool _isSending = false;
  MessageModel? _replyingTo;

  String get _chatId =>
      ChatModel.buildChatId(widget.currentUid, widget.peerUser.uid);

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    NotificationService.instance.activeChatId = _chatId;
    _chatService.markChatAsRead(chatId: _chatId, uid: widget.currentUid);
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.peerUser.uid != widget.peerUser.uid) {
      _messageController.clear();
      _replyingTo = null;
      NotificationService.instance.activeChatId = _chatId;
      _chatService.markChatAsRead(chatId: _chatId, uid: widget.currentUid);
    }
  }

  @override
  void dispose() {
    if (NotificationService.instance.activeChatId == _chatId) {
      NotificationService.instance.activeChatId = null;
    }
    _messageController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final replyTarget = _replyingTo;
    final replySenderName = replyTarget == null
        ? null
        : (replyTarget.senderId == widget.currentUid
            ? 'You'
            : widget.peerUser.name);

    _messageController.clear();
    setState(() {
      _isSending = true;
      _replyingTo = null;
    });

    try {
      await _chatService.sendMessage(
        senderId: widget.currentUid,
        receiverId: widget.peerUser.uid,
        text: text,
        replyTo: replyTarget,
        repliedToSenderName: replySenderName,
      );
    } catch (e) {
      if (mounted) {
        _messageController.text = text;
        _messageController.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to send message: $e'),
              backgroundColor: AppColors.errorRed,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _focusNode.requestFocus();
      }
    }
  }

  Future<void> _showMessageActions(MessageModel message) async {
    if (message.id.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final myReaction = message.reactions[widget.currentUid];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: _reactionEmojis.map((emoji) {
                      final isSelected = myReaction == emoji;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _chatService.toggleReaction(
                              chatId: _chatId,
                              messageId: message.id,
                              uid: widget.currentUid,
                              emoji: emoji,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.accentMint
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.reply_rounded),
                  title: const Text('Reply'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    setState(() => _replyingTo = message);
                    _focusNode.requestFocus();
                  },
                ),
                if (message.senderId == widget.currentUid)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.errorRed,
                    ),
                    title: const Text(
                      'Delete Message',
                      style: TextStyle(color: AppColors.errorRed),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _confirmDeleteMessage(message);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteMessage(MessageModel message) async {
    if (message.senderId != widget.currentUid || message.id.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'This will permanently remove the message from this conversation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.errorRed),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _chatService.deleteMessage(
        chatId: _chatId,
        messageId: message.id,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not delete message: $e'),
            backgroundColor: AppColors.errorRed,
          ),
        );
      }
    }
  }

  void _scrollToMessage(List<MessageModel> messages, String? targetId) {
    if (targetId == null || targetId.isEmpty) return;
    final idx = messages.indexWhere((m) => m.id == targetId);
    if (idx == -1) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Original message is no longer available.'),
          ),
        );
      return;
    }
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        idx * 72.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final chatBody = Column(
      children: [
        if (widget.embedded)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                bottom: BorderSide(color: theme.colorScheme.outline),
              ),
            ),
            child: _PeerHeader(peerUser: widget.peerUser),
          ),
        Expanded(
          child: StreamBuilder<List<MessageModel>>(
            stream: _chatService.streamMessages(_chatId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 48,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Unable to load messages',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                );
              }

              final messages = snapshot.data ?? const <MessageModel>[];
              if (messages.isNotEmpty) {
                _chatService.markChatAsRead(
                  chatId: _chatId,
                  uid: widget.currentUid,
                );
              }

              if (messages.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 38,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No messages yet',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Say hello to ${widget.peerUser.name} to start your real-time conversation!',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                controller: _scrollController,
                reverse: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isMe = message.senderId == widget.currentUid;
                  final currentDay = message.timestamp ?? DateTime.now();
                  final olderDay = index + 1 < messages.length
                      ? (messages[index + 1].timestamp ?? DateTime.now())
                      : null;
                  final showDateHeader =
                      olderDay == null || !_isSameDay(currentDay, olderDay);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showDateHeader)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                DateFormatter.formatDayHeader(currentDay),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      MessageBubble(
                        message: message,
                        isMe: isMe,
                        currentUid: widget.currentUid,
                        onLongPress: () => _showMessageActions(message),
                        onSecondaryTap: () => _showMessageActions(message),
                        onReplyTap: () => _scrollToMessage(
                          messages,
                          message.repliedToMessageId,
                        ),
                        onReactionTap: (emoji) {
                          if (message.id.isNotEmpty) {
                            _chatService.toggleReaction(
                              chatId: _chatId,
                              messageId: message.id,
                              uid: widget.currentUid,
                              emoji: emoji,
                            );
                          }
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
        if (_replyingTo != null)
          _ReplyBanner(
            senderName: _replyingTo!.senderId == widget.currentUid
                ? 'You'
                : widget.peerUser.name,
            text: _replyingTo!.message,
            onCancel: () => setState(() => _replyingTo = null),
          ),
        _MessageComposer(
          controller: _messageController,
          focusNode: _focusNode,
          isSending: _isSending,
          onSend: _sendMessage,
        ),
      ],
    );

    if (widget.embedded) {
      return Material(
        color: theme.brightness == Brightness.dark
            ? AppColors.chatCanvasDark
            : AppColors.chatCanvasLight,
        child: chatBody,
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _PeerHeader(peerUser: widget.peerUser),
      ),
      body: SafeArea(
        child: Container(
          color: theme.brightness == Brightness.dark
              ? AppColors.chatCanvasDark
              : AppColors.chatCanvasLight,
          child: chatBody,
        ),
      ),
    );
  }
}

class _ReplyBanner extends StatelessWidget {
  final String senderName;
  final String text;
  final VoidCallback onCancel;

  const _ReplyBanner({
    required this.senderName,
    required this.text,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outline),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: const Border(
            left: BorderSide(color: AppColors.primaryGreen, width: 4),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Replying to $senderName',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Cancel reply',
              onPressed: onCancel,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeerHeader extends StatelessWidget {
  final UserModel peerUser;

  const _PeerHeader({required this.peerUser});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        UserAvatar(
          name: peerUser.name,
          photoUrl: peerUser.photoURL,
          colorSeed: peerUser.uid,
          radius: 19,
          isOnline: peerUser.isOnline,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                peerUser.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                peerUser.formattedUsername.isNotEmpty
                    ? (peerUser.isOnline
                        ? '${peerUser.formattedUsername} • online'
                        : peerUser.formattedUsername)
                    : (peerUser.isOnline ? 'online' : peerUser.email),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: peerUser.isOnline
                      ? AppColors.accentGreen
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageComposer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSending;
  final VoidCallback onSend;

  const _MessageComposer({
    required this.controller,
    required this.focusNode,
    required this.isSending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            tooltip: 'Quick emoji',
            onPressed: () {
              final current = controller.text;
              controller.text = '$current😊';
              controller.selection = TextSelection.fromPosition(
                TextPosition(offset: controller.text.length),
              );
              focusNode.requestFocus();
            },
            icon: Icon(
              Icons.emoji_emotions_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              textInputAction: TextInputAction.send,
              minLines: 1,
              maxLines: 4,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(
                    color: AppColors.electricViolet,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 46,
            width: 46,
            child: FilledButton(
              onPressed: isSending ? null : onSend,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
                backgroundColor: AppColors.electricViolet,
              ),
              child: isSending
                  ? SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          theme.colorScheme.onPrimary,
                        ),
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
