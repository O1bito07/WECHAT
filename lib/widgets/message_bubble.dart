import 'package:material_ui/material_ui.dart';
import '../models/message_model.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';

/// Rounded chat bubble differentiating sent and received messages with timestamps.
class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final VoidCallback? onLongPress;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.onLongPress,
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

    final textColor =
        isMe ? AppColors.pureWhite : theme.colorScheme.onSurface;
    final timeColor = isMe
        ? AppColors.pureWhite.withValues(alpha: 0.8)
        : theme.colorScheme.onSurfaceVariant;

    final timeLabel = message.timestamp != null
        ? DateFormatter.formatTime(message.timestamp!)
        : 'Sending...';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width > 700
                ? 460
                : MediaQuery.of(context).size.width * 0.76,
          ),
          child: GestureDetector(
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMe ? 18 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 18),
                ),
                border: isMe
                    ? null
                    : Border.all(
                        color: theme.colorScheme.outline.withValues(alpha: 0.7),
                      ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SelectableText(
                    message.message,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: textColor,
                      height: 1.38,
                    ),
                  ),
                  const SizedBox(height: 4),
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
                          size: 13,
                          color: timeColor,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
