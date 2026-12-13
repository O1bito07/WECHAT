import 'package:material_ui/material_ui.dart';
import '../models/message_model.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';

/// Rounded chat bubble differentiating sent and received messages, with
/// quoted reply preview, emoji reactions, and timestamps.
class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final String currentUid;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;
  final VoidCallback? onReplyTap;
  final ValueChanged<String>? onReactionTap;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.currentUid = '',
    this.onLongPress,
    this.onSecondaryTap,
    this.onReplyTap,
    this.onReactionTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bubbleColor = isMe
        ? (isDark ? AppColors.sentBubbleDark : AppColors.sentBubbleLight)
        : (isDark
            ? AppColors.receivedBubbleDark
            : AppColors.receivedBubbleLight);

    final textColor = isMe
        ? AppColors.softWhite
        : (isDark ? AppColors.softWhite : AppColors.lightTextPrimary);
    final timeColor = isMe
        ? AppColors.softWhite.withValues(alpha: 0.78)
        : (isDark ? AppColors.mutedBlueGrey : AppColors.lightTextSecondary);

    final timeLabel = message.timestamp != null
        ? DateFormatter.formatTime(message.timestamp!)
        : 'Sending...';

    // Group reactions by emoji -> count
    final groupedReactions = <String, int>{};
    for (final emoji in message.reactions.values) {
      groupedReactions[emoji] = (groupedReactions[emoji] ?? 0) + 1;
    }
    final myReaction = message.reactions[currentUid];

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width > 700
                ? 460
                : MediaQuery.of(context).size.width * 0.78,
          ),
          child: Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onLongPress: onLongPress,
                onSecondaryTap: onSecondaryTap ?? onLongPress,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: isMe ? null : bubbleColor,
                    gradient: isMe
                        ? const LinearGradient(
                            colors: [
                              AppColors.electricViolet,
                              AppColors.deepViolet,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMe ? 18 : 6),
                      bottomRight: Radius.circular(isMe ? 6 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: isMe
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (message.isReply) ...[
                        GestureDetector(
                          onTap: onReplyTap,
                          child: Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.22 : 0.06,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: const Border(
                                left: BorderSide(
                                  color: AppColors.primaryGreen,
                                  width: 3.5,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  message.repliedToSenderName ?? 'Original message',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  message.repliedToText ?? 'Message unavailable',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: timeColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      SelectableText(
                        message.message,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: textColor,
                          height: 1.36,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            timeLabel,
                            style: TextStyle(
                              fontSize: 11,
                              color: timeColor,
                            ),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 4),
                            Icon(
                              message.timestamp != null
                                  ? Icons.done_all_rounded
                                  : Icons.schedule_rounded,
                              size: 14,
                              color: message.timestamp != null
                                  ? AppColors.cyanAccent
                                  : timeColor,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (groupedReactions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(
                    spacing: 4,
                    children: groupedReactions.entries.map((entry) {
                      final isMine = myReaction == entry.key;
                      return GestureDetector(
                        onTap: onReactionTap != null
                            ? () => onReactionTap!(entry.key)
                            : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isMine
                                ? AppColors.accentMint
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isMine
                                  ? AppColors.primaryGreen
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          child: Text(
                            entry.value > 1
                                ? '${entry.key} ${entry.value}'
                                : entry.key,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
