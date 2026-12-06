import 'package:material_ui/material_ui.dart';
import '../utils/app_colors.dart';

/// Displays a user's profile image when available, with an initials fallback
/// and an optional online status indicator dot.
class UserAvatar extends StatelessWidget {
  final String name;
  final String photoUrl;
  final String colorSeed;
  final double radius;
  final bool isOnline;

  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl = '',
    this.colorSeed = '',
    this.radius = 22,
    this.isOnline = false,
  });

  String get _initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = AppColors.avatarColorFor(
      colorSeed.isNotEmpty ? colorSeed : name,
    );
    final trimmedUrl = photoUrl.trim();
    final diameter = radius * 2;

    final avatar = trimmedUrl.isNotEmpty
        ? ClipOval(
            child: Image.network(
              trimmedUrl,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _InitialsAvatar(
                initials: _initials,
                bgColor: bgColor,
                radius: radius,
              ),
            ),
          )
        : _InitialsAvatar(
            initials: _initials,
            bgColor: bgColor,
            radius: radius,
          );

    if (!isOnline) return avatar;

    final dotSize = (radius * 0.56).clamp(10.0, 16.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: AppColors.onlineGreen,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initials;
  final Color bgColor;
  final double radius;

  const _InitialsAvatar({
    required this.initials,
    required this.bgColor,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.pureWhite,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.76,
        ),
      ),
    );
  }
}
