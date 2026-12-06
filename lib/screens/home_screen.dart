import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../widgets/user_avatar.dart';
import '../widgets/user_tile.dart';
import '../widgets/wechat_logo.dart';
import 'chat_screen.dart';

/// Main authenticated dashboard displaying current user info, search bar,
/// recent conversations with last-message previews, and registered contacts.
class HomeScreen extends StatefulWidget {
  static const String routeName = '/home';

  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _chatService = ChatService();

  String _searchQuery = '';
  int _selectedTabIndex = 0; // 0 = Chats, 1 = People
  UserModel? _selectedPeer;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of WECHAT?'),
        content: const Text('You can sign back in anytime with your email.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.errorRed),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authService.signOut();
    }
  }

  void _openConversation(String currentUid, UserModel peer, bool isWide) {
    if (isWide) {
      setState(() => _selectedPeer = peer);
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

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                const WechatLogo(size: 34, showTitle: false),
                const SizedBox(width: 10),
                const Text('WECHAT'),
                if (isWide) ...[
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Real-Time Chat',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Find users',
                onPressed: () => Navigator.of(context).pushNamed('/search'),
                icon: const Icon(Icons.person_search_rounded),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: () => Navigator.of(context).pushNamed('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
              IconButton(
                tooltip: 'Logout',
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12, left: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Navigator.of(context).pushNamed('/profile'),
                  child: Tooltip(
                    message: 'Profile (${currentUser.name})',
                    child: UserAvatar(
                      name: currentUser.name,
                      photoUrl: currentUser.photoURL,
                      colorSeed: currentUser.uid,
                      radius: 17,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: StreamBuilder<List<UserModel>>(
              stream: _firestoreService.streamAllOtherUsers(currentUid),
              builder: (context, usersSnap) {
                return StreamBuilder<List<ChatModel>>(
                  stream: _chatService.streamUserChats(currentUid),
                  builder: (context, chatsSnap) {
                    final sidebar = _buildSidebar(
                      context: context,
                      theme: theme,
                      currentUser: currentUser,
                      usersSnap: usersSnap,
                      chatsSnap: chatsSnap,
                      isWide: isWide,
                    );

                    if (!isWide) {
                      return sidebar;
                    }

                    return Row(
                      children: [
                        Container(
                          width: 380,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            border: Border(
                              right: BorderSide(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ),
                          child: sidebar,
                        ),
                        Expanded(
                          child: _selectedPeer != null
                              ? ChatScreen(
                                  key: ValueKey(_selectedPeer!.uid),
                                  currentUid: currentUid,
                                  peerUser: _selectedPeer!,
                                  embedded: true,
                                )
                              : _EmptyDetailPane(
                                  currentUser: currentUser,
                                  onSearchTap: () => Navigator.of(context)
                                      .pushNamed('/search'),
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => Navigator.of(context).pushNamed('/search'),
                  icon: const Icon(Icons.add_comment_rounded),
                  label: const Text('New Chat'),
                ),
        );
      },
    );
  }

  Widget _buildSidebar({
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

    final lowerQuery = _searchQuery.toLowerCase();
    final filteredUsers = lowerQuery.isEmpty
        ? otherUsers
        : otherUsers
            .where((u) => u.name.toLowerCase().contains(lowerQuery))
            .toList();

    final filteredChats = lowerQuery.isEmpty
        ? chats
        : chats.where((chat) {
            final peerId = chat.otherParticipantId(currentUser.uid);
            final peer = usersById[peerId];
            if (peer == null) return false;
            return peer.name.toLowerCase().contains(lowerQuery);
          }).toList();

    return Column(
      children: [
        // Current User Summary Card
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: InkWell(
            onTap: () => Navigator.of(context).pushNamed('/profile'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.16),
                ),
              ),
              child: Row(
                children: [
                  UserAvatar(
                    name: currentUser.name,
                    photoUrl: currentUser.photoURL,
                    colorSeed: currentUser.uid,
                    radius: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentUser.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          currentUser.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.manage_accounts_outlined,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value.trim()),
            decoration: InputDecoration(
              hintText: 'Search users by name...',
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
        // Chats / Registered Users Switcher
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment<int>(
                value: 0,
                icon: const Icon(Icons.forum_outlined, size: 18),
                label: Text('Chats (${filteredChats.length})'),
              ),
              ButtonSegment<int>(
                value: 1,
                icon: const Icon(Icons.people_outline_rounded, size: 18),
                label: Text('Users (${filteredUsers.length})'),
              ),
            ],
            selected: {_selectedTabIndex},
            onSelectionChanged: (selection) {
              setState(() => _selectedTabIndex = selection.first);
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _buildListBody(
            theme: theme,
            currentUser: currentUser,
            usersSnap: usersSnap,
            chatsSnap: chatsSnap,
            usersById: usersById,
            filteredChats: filteredChats,
            filteredUsers: filteredUsers,
            isWide: isWide,
          ),
        ),
      ],
    );
  }

  Widget _buildListBody({
    required ThemeData theme,
    required UserModel currentUser,
    required AsyncSnapshot<List<UserModel>> usersSnap,
    required AsyncSnapshot<List<ChatModel>> chatsSnap,
    required Map<String, UserModel> usersById,
    required List<ChatModel> filteredChats,
    required List<UserModel> filteredUsers,
    required bool isWide,
  }) {
    if (usersSnap.hasError || chatsSnap.hasError) {
      final error = usersSnap.error ?? chatsSnap.error;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 42,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 10),
              Text(
                'Could not load conversations',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                '$error',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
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

    if (_selectedTabIndex == 0) {
      if (filteredChats.isEmpty) {
        return _EmptyListState(
          icon: Icons.chat_bubble_outline_rounded,
          title: _searchQuery.isNotEmpty
              ? 'No matching conversations'
              : 'No recent conversations',
          subtitle: _searchQuery.isNotEmpty
              ? 'Try another name or switch to the Users tab.'
              : 'Pick a user from the Users tab to start chatting.',
          actionLabel: _searchQuery.isEmpty ? 'Browse Users' : null,
          onAction: _searchQuery.isEmpty
              ? () => setState(() => _selectedTabIndex = 1)
              : null,
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
        itemCount: filteredChats.length,
        separatorBuilder: (_, _) => const SizedBox(height: 4),
        itemBuilder: (context, index) {
          final chat = filteredChats[index];
          final peerId = chat.otherParticipantId(currentUser.uid);
          final peer = usersById[peerId] ??
              UserModel(
                uid: peerId,
                name: 'WECHAT User',
                email: '',
              );
          final isSelected = isWide && _selectedPeer?.uid == peer.uid;
          final previewPrefix =
              chat.lastSenderId == currentUser.uid ? 'You: ' : '';
          final preview = chat.lastMessage.isNotEmpty
              ? '$previewPrefix${chat.lastMessage}'
              : 'No messages yet';

          return Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.colorScheme.primaryContainer.withValues(alpha: 0.6)
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary.withValues(alpha: 0.45)
                    : theme.colorScheme.outline.withValues(alpha: 0.7),
              ),
            ),
            child: UserTile(
              user: peer,
              subtitle: preview,
              trailingTime: DateFormatter.formatChatListTime(
                chat.lastMessageTime,
              ),
              highlightSubtitle: chat.lastSenderId != currentUser.uid &&
                  chat.lastMessage.isNotEmpty,
              onTap: () => _openConversation(currentUser.uid, peer, isWide),
            ),
          );
        },
      );
    }

    if (filteredUsers.isEmpty) {
      return _EmptyListState(
        icon: Icons.people_outline_rounded,
        title: _searchQuery.isNotEmpty
            ? 'No users match "$_searchQuery"'
            : 'No other registered users yet',
        subtitle: _searchQuery.isNotEmpty
            ? 'Check the spelling and try again.'
            : 'Register a second account to test real-time messaging!',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
      itemCount: filteredUsers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final user = filteredUsers[index];
        final isSelected = isWide && _selectedPeer?.uid == user.uid;

        return Container(
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.6)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.45)
                  : theme.colorScheme.outline.withValues(alpha: 0.7),
            ),
          ),
          child: UserTile(
            user: user,
            subtitle: user.email,
            onTap: () => _openConversation(currentUser.uid, user, isWide),
          ),
        );
      },
    );
  }
}

class _EmptyListState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyListState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 46,
              color: theme.colorScheme.primary.withValues(alpha: 0.75),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: onAction,
                icon: const Icon(Icons.people_outline_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyDetailPane extends StatelessWidget {
  final UserModel currentUser;
  final VoidCallback onSearchTap;

  const _EmptyDetailPane({
    required this.currentUser,
    required this.onSearchTap,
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
              const WechatLogo(size: 72, showTitle: true),
              const SizedBox(height: 12),
              Text(
                'Hello, ${currentUser.name}!',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Select a conversation or registered user on the left to start messaging in real time.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onSearchTap,
                icon: const Icon(Icons.person_search_rounded),
                label: const Text('Find a User'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
