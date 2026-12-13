import 'package:material_ui/material_ui.dart';
import '../models/user_model.dart';
import '../utils/app_colors.dart';
import 'user_avatar.dart';

/// List tile displaying a user contact or recent conversation preview.
class UserTile extends StatelessWidget {
  final UserModel user;
  final String subtitle;
  final String? trailingTime;
  final int unreadCount;
  final bool highlightSubtitle;
  final VoidCallback onTap;

  const UserTile({
    super.key,
    required this.user,
    required this.subtitle,
    required this.onTap,
    this.trailingTime,
    this.unreadCount = 0,
    this.highlightSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              UserAvatar(
                name: user.name,
                photoUrl: user.photoURL,
                colorSeed: user.uid,
                radius: 24,
                isOnline: user.isOnline,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (trailingTime != null && trailingTime!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            trailingTime!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: unreadCount > 0
                                  ? AppColors.cyanAccent
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: unreadCount > 0
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: highlightSubtitle
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: highlightSubtitle
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (unreadCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.electricViolet,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              style: const TextStyle(
                                color: AppColors.pureWhite,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
