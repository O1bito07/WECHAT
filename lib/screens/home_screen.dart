import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/theme_controller.dart';
import '../utils/validators.dart';
import '../widgets/user_avatar.dart';
import '../widgets/user_tile.dart';
import '../widgets/wechat_logo.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'user_search_screen.dart';

enum _ChatFilter { all, unread, recent }

/// Main authenticated Convo shell with Top Navigation (Chats, Discover,
/// Profile, Settings), redesigned chat list, and two-panel desktop layout.
class HomeScreen extends StatefulWidget {
  static const String routeName = '/home';

  final ThemeController? themeController;

  const HomeScreen({super.key, this.themeController});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _firestoreService = FirestoreService();
  final _chatService = ChatService();

  String _searchQuery = '';
  int _navIndex = 0; // 0: Chats, 1: Discover, 2: Profile, 3: Settings
  _ChatFilter _chatFilter = _ChatFilter.all;
  UserModel? _selectedPeer;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openConversation(String currentUid, UserModel peer, bool isWide) {
    if (isWide) {
      setState(() {
        _selectedPeer = peer;
        _navIndex = 0;
      });
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          currentUid: currentUid,
          peerUser: peer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final currentUid = authUser.uid;
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 840;
    final themeController = widget.themeController ?? ThemeController();

    return StreamBuilder<UserModel?>(
      stream: _firestoreService.streamUserProfile(currentUid),
      builder: (context, profileSnap) {
        final currentUser = profileSnap.data ??
            UserModel(
              uid: currentUid,
              name: (authUser.displayName ?? '').trim().isNotEmpty
                  ? authUser.displayName!.trim()
                  : (authUser.email ?? 'User').split('@').first,
              email: authUser.email ?? '',
              photoURL: authUser.photoURL ?? '',
            );

        return StreamBuilder<List<UserModel>>(
          stream: _firestoreService.streamAllOtherUsers(currentUid),
          builder: (context, usersSnap) {
            return StreamBuilder<List<ChatModel>>(
              stream: _chatService.streamUserChats(currentUid),
              builder: (context, chatsSnap) {
                final chats = chatsSnap.data ?? const <ChatModel>[];
                final totalUnread = chats.fold<int>(
                  0,
                  (sum, c) => sum + c.unreadCountFor(currentUid),
                );

                return Scaffold(
                  body: SafeArea(
                    child: Column(
                      children: [
                        _TopNavBar(
                          currentUser: currentUser,
                          selectedIndex: _navIndex,
                          totalUnread: totalUnread,
                          isWide: isWide,
                          onSelectIndex: (idx) =>
                              setState(() => _navIndex = idx),
                          onAvatarTap: () => setState(() => _navIndex = 2),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: _buildBody(
                              context: context,
                              theme: theme,
                              currentUser: currentUser,
                              usersSnap: usersSnap,
                              chatsSnap: chatsSnap,
                              themeController: themeController,
                              isWide: isWide,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required ThemeData theme,
    required UserModel currentUser,
    required AsyncSnapshot<List<UserModel>> usersSnap,
    required AsyncSnapshot<List<ChatModel>> chatsSnap,
    required ThemeController themeController,
    required bool isWide,
  }) {
    if (!isWide) {
      return _buildTabContent(
        context: context,
        theme: theme,
        currentUser: currentUser,
        usersSnap: usersSnap,
        chatsSnap: chatsSnap,
        themeController: themeController,
        isWide: false,
      );
    }

    if (_navIndex != 0) {
      return _buildTabContent(
        context: context,
        theme: theme,
        currentUser: currentUser,
        usersSnap: usersSnap,
        chatsSnap: chatsSnap,
        themeController: themeController,
        isWide: true,
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 370,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: _buildChatsPanel(
                context: context,
                theme: theme,
                currentUser: currentUser,
                usersSnap: usersSnap,
                chatsSnap: chatsSnap,
                isWide: true,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: _selectedPeer != null
                    ? ChatScreen(
                        key: ValueKey(_selectedPeer!.uid),
                        currentUid: currentUser.uid,
                        peerUser: _selectedPeer!,
                        embedded: true,
                      )
                    : _EmptyDetailPane(
                        currentUser: currentUser,
                        onDiscoverTap: () => setState(() => _navIndex = 1),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent({
    required BuildContext context,
    required ThemeData theme,
    required UserModel currentUser,
    required AsyncSnapshot<List<UserModel>> usersSnap,
    required AsyncSnapshot<List<ChatModel>> chatsSnap,
    required ThemeController themeController,
    required bool isWide,
  }) {
    switch (_navIndex) {
      case 1:
        return UserSearchScreen(
          embedded: true,
          onUserSelected: (peer) =>
              _openConversation(currentUser.uid, peer, isWide),
        );
      case 2:
        return const ProfileScreen(embedded: true);
      case 3:
        return SettingsScreen(
          themeController: themeController,
          embedded: true,
        );
      default:
        return _buildChatsPanel(
          context: context,
          theme: theme,
          currentUser: currentUser,
          usersSnap: usersSnap,
          chatsSnap: chatsSnap,
          isWide: isWide,
        );
    }
  }

  Widget _buildChatsPanel({
    required BuildContext context,
    required ThemeData theme,
    required UserModel currentUser,
    required AsyncSnapshot<List<UserModel>> usersSnap,
    required AsyncSnapshot<List<ChatModel>> chatsSnap,
    required bool isWide,
  }) {
    final otherUsers = usersSnap.data ?? const <UserModel>[];
    final usersById = {for (final user in otherUsers) user.uid: user};
    final chats = chatsSnap.data ?? const <ChatModel>[];

    final cleanedQuery =
        Validators.normalizeUsername(_searchQuery).toLowerCase();
    var filteredChats = cleanedQuery.isEmpty
        ? chats
        : chats.where((chat) {
            final peerId = chat.otherParticipantId(currentUser.uid);
            final peer = usersById[peerId];
            if (peer == null) return false;
            return peer.name.toLowerCase().contains(cleanedQuery) ||
                peer.usernameLowercase.contains(cleanedQuery);
          }).toList();

    if (_chatFilter == _ChatFilter.unread) {
      filteredChats = filteredChats
          .where((c) => c.unreadCountFor(currentUser.uid) > 0)
          .toList();
    } else if (_chatFilter == _ChatFilter.recent) {
      final cutoff = DateTime.now().subtract(const Duration(days: 7));
      filteredChats = filteredChats
          .where(
            (c) =>
                c.lastMessageTime != null &&
                c.lastMessageTime!.isAfter(cutoff),
          )
          .toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Row(
            children: [
              Text(
                'Messages',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Discover people',
                onPressed: () => setState(() => _navIndex = 1),
                icon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.electricViolet,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value.trim()),
            decoration: InputDecoration(
              hintText: 'Search people or @username...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              _FilterPill(
                label: 'All',
                selected: _chatFilter == _ChatFilter.all,
                onTap: () => setState(() => _chatFilter = _ChatFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Unread',
                selected: _chatFilter == _ChatFilter.unread,
                onTap: () => setState(() => _chatFilter = _ChatFilter.unread),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Recent',
                selected: _chatFilter == _ChatFilter.recent,
                onTap: () => setState(() => _chatFilter = _ChatFilter.recent),
              ),
            ],
          ),
        ),
        Expanded(
          child: _buildChatsList(
            theme: theme,
            currentUser: currentUser,
            usersSnap: usersSnap,
            chatsSnap: chatsSnap,
            usersById: usersById,
            filteredChats: filteredChats,
            isWide: isWide,
          ),
        ),
      ],
    );
  }

  Widget _buildChatsList({
    required ThemeData theme,
    required UserModel currentUser,
    required AsyncSnapshot<List<UserModel>> usersSnap,
    required AsyncSnapshot<List<ChatModel>> chatsSnap,
    required Map<String, UserModel> usersById,
    required List<ChatModel> filteredChats,
    required bool isWide,
  }) {
    if (usersSnap.hasError || chatsSnap.hasError) {
      final error = usersSnap.error ?? chatsSnap.error;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Could not load conversations: $error',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final waitingInitial = (usersSnap.connectionState == ConnectionState.waiting &&
            !usersSnap.hasData) ||
        (chatsSnap.connectionState == ConnectionState.waiting &&
            !chatsSnap.hasData);

    if (waitingInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredChats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.electricViolet.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  size: 38,
                  color: AppColors.electricViolet,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _searchQuery.isNotEmpty
                    ? 'No matching conversations'
                    : 'No conversations yet',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                _searchQuery.isNotEmpty
                    ? 'Try Discover to find users by @username.'
                    : 'Tap Discover to find friends by @username and start chatting.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => setState(() => _navIndex = 1),
                icon: const Icon(Icons.explore_rounded),
                label: const Text('Discover Users'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
      itemCount: filteredChats.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final chat = filteredChats[index];
        final peerId = chat.otherParticipantId(currentUser.uid);
        final peer = usersById[peerId] ??
            UserModel(
              uid: peerId,
              name: 'Convo User',
              email: '',
            );
        final isSelected = isWide && _selectedPeer?.uid == peer.uid;
        final previewPrefix =
            chat.lastSenderId == currentUser.uid ? 'You: ' : '';
        final preview = chat.lastMessage.isNotEmpty
            ? '$previewPrefix${chat.lastMessage}'
            : (peer.formattedUsername.isNotEmpty
                ? peer.formattedUsername
                : 'No messages yet');

        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.electricViolet.withValues(alpha: 0.22)
                : theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? AppColors.electricViolet
                  : theme.colorScheme.outline.withValues(alpha: 0.6),
            ),
          ),
          child: UserTile(
            user: peer,
            subtitle: preview,
            trailingTime: DateFormatter.formatChatListTime(
              chat.lastMessageTime,
            ),
            unreadCount: chat.unreadCountFor(currentUser.uid),
            highlightSubtitle:
                chat.lastSenderId != currentUser.uid && chat.lastMessage.isNotEmpty,
            onTap: () => _openConversation(currentUser.uid, peer, isWide),
          ),
        );
      },
    );
  }
}

class _TopNavBar extends StatelessWidget {
  final UserModel currentUser;
  final int selectedIndex;
  final int totalUnread;
  final bool isWide;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onAvatarTap;

  const _TopNavBar({
    required this.currentUser,
    required this.selectedIndex,
    required this.totalUnread,
    required this.isWide,
    required this.onSelectIndex,
    required this.onAvatarTap,
  });

  static const _items = [
    (0, 'Chats', Icons.chat_bubble_outline_rounded),
    (1, 'Discover', Icons.explore_outlined),
    (2, 'Profile', Icons.person_outline_rounded),
    (3, 'Settings', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outline),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 24 : 16,
        vertical: 10,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const ConvoWordmark(fontSize: 28),
              if (isWide) ...[
                const Spacer(),
                ..._items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _TopNavItem(
                      label: item.$2,
                      selected: selectedIndex == item.$1,
                      onTap: () => onSelectIndex(item.$1),
                    ),
                  ),
                ),
                const Spacer(),
              ] else
                const Spacer(),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    tooltip: totalUnread > 0
                        ? '$totalUnread unread messages'
                        : 'Notifications',
                    onPressed: () => onSelectIndex(0),
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  if (totalUnread > 0)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppColors.cyanAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: onAvatarTap,
                child: UserAvatar(
                  name: currentUser.name,
                  photoUrl: currentUser.photoURL,
                  colorSeed: currentUser.uid,
                  radius: 18,
                  isOnline: true,
                ),
              ),
            ],
          ),
          if (!isWide) ...[
            const SizedBox(height: 10),
            Row(
              children: _items
                  .map(
                    (item) => Expanded(
                      child: _TopNavItem(
                        label: item.$2,
                        selected: selectedIndex == item.$1,
                        compact: true,
                        onTap: () => onSelectIndex(item.$1),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _TopNavItem extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _TopNavItem({
    required this.label,
    required this.selected,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 16,
          vertical: compact ? 8 : 9,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.electricViolet.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: selected
                ? AppColors.electricViolet
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.electricViolet
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected
                ? AppColors.softWhite
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _EmptyDetailPane extends StatelessWidget {
  final UserModel currentUser;
  final VoidCallback onDiscoverTap;

  const _EmptyDetailPane({
    required this.currentUser,
    required this.onDiscoverTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ConvoLogo(size: 72, showTitle: true),
              const SizedBox(height: 14),
              Text(
                'Hello, ${currentUser.name}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              if (currentUser.formattedUsername.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  currentUser.formattedUsername,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.cyanAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                'Select a conversation on the left or open Discover to find someone by @username.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onDiscoverTap,
                icon: const Icon(Icons.explore_rounded),
                label: const Text('Discover Users'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
