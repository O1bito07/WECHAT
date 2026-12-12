import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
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

/// Main authenticated dashboard with WhatsApp-inspired navigation:
/// Bottom navigation (Chats, Search, Profile, Settings) on mobile and
/// a two-panel messaging layout on desktop/web.
class HomeScreen extends StatefulWidget {
  static const String routeName = '/home';

  final ThemeController? themeController;

  const HomeScreen({super.key, this.themeController});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _chatService = ChatService();

  String _searchQuery = '';
  int _navIndex = 0; // 0: Chats, 1: Search, 2: Profile, 3: Settings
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
        title: const Text('Log out of Convo?'),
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

        return Scaffold(
          appBar: AppBar(
            backgroundColor: theme.brightness == Brightness.dark
                ? AppColors.darkSurface
                : AppColors.primaryGreen,
            foregroundColor: AppColors.pureWhite,
            titleTextStyle: const TextStyle(
              color: AppColors.pureWhite,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
            title: const Text('Convo'),
            actions: [
              IconButton(
                tooltip: 'Search by @username',
                onPressed: () {
                  if (isWide) {
                    setState(() => _navIndex = 1);
                  } else {
                    Navigator.of(context).pushNamed('/search');
                  }
                },
                icon: const Icon(Icons.search_rounded),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (value) {
                  if (value == 'profile') {
                    Navigator.of(context).pushNamed('/profile');
                  } else if (value == 'settings') {
                    Navigator.of(context).pushNamed('/settings');
                  } else if (value == 'logout') {
                    _confirmLogout();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'profile',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.person_outline_rounded),
                      title: Text('Profile'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'settings',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.settings_outlined),
                      title: Text('Settings'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'logout',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.logout_rounded),
                      title: Text('Logout'),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12, left: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Navigator.of(context).pushNamed('/profile'),
                  child: UserAvatar(
                    name: currentUser.name,
                    photoUrl: currentUser.photoURL,
                    colorSeed: currentUser.uid,
                    radius: 16,
                  ),
                ),
              ),
            ],
          ),
          body: StreamBuilder<List<UserModel>>(
            stream: _firestoreService.streamAllOtherUsers(currentUid),
            builder: (context, usersSnap) {
              return StreamBuilder<List<ChatModel>>(
                stream: _chatService.streamUserChats(currentUid),
                builder: (context, chatsSnap) {
                  if (isWide) {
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
                          child: Column(
                            children: [
                              Expanded(
                                child: _buildTabContent(
                                  context: context,
                                  theme: theme,
                                  currentUser: currentUser,
                                  usersSnap: usersSnap,
                                  chatsSnap: chatsSnap,
                                  themeController: themeController,
                                  isWide: true,
                                ),
                              ),
                              _buildBottomNav(theme),
                            ],
                          ),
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
                                  onSearchTap: () =>
                                      setState(() => _navIndex = 1),
                                ),
                        ),
                      ],
                    );
                  }

                  return _buildTabContent(
                    context: context,
                    theme: theme,
                    currentUser: currentUser,
                    usersSnap: usersSnap,
                    chatsSnap: chatsSnap,
                    themeController: themeController,
                    isWide: false,
                  );
                },
              );
            },
          ),
          bottomNavigationBar: isWide ? null : _buildBottomNav(theme),
          floatingActionButton: (!isWide && _navIndex == 0)
              ? FloatingActionButton(
                  onPressed: () => setState(() => _navIndex = 1),
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: AppColors.pureWhite,
                  tooltip: 'New Chat',
                  child: const Icon(Icons.add_comment_rounded),
                )
              : null,
        );
      },
    );
  }

  Widget _buildBottomNav(ThemeData theme) {
    return NavigationBar(
      selectedIndex: _navIndex,
      onDestinationSelected: (index) => setState(() => _navIndex = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.chat_outlined),
          selectedIcon: Icon(Icons.chat_rounded),
          label: 'Chats',
        ),
        NavigationDestination(
          icon: Icon(Icons.search_rounded),
          selectedIcon: Icon(Icons.person_search_rounded),
          label: 'Search',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'Settings',
        ),
      ],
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
    final filteredChats = cleanedQuery.isEmpty
        ? chats
        : chats.where((chat) {
            final peerId = chat.otherParticipantId(currentUser.uid);
            final peer = usersById[peerId];
            if (peer == null) return false;
            return peer.name.toLowerCase().contains(cleanedQuery) ||
                peer.usernameLowercase.contains(cleanedQuery);
          }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value.trim()),
            decoration: InputDecoration(
              hintText: 'Search chats or @username...',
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
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 46,
                color: theme.colorScheme.primary.withValues(alpha: 0.75),
              ),
              const SizedBox(height: 12),
              Text(
                _searchQuery.isNotEmpty
                    ? 'No matching conversations'
                    : 'No recent conversations',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                _searchQuery.isNotEmpty
                    ? 'Try searching in the Search tab by @username.'
                    : 'Search for a user by @username to start chatting!',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: () => setState(() => _navIndex = 1),
                icon: const Icon(Icons.person_search_rounded),
                label: const Text('Find by @username'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 80),
      itemCount: filteredChats.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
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
            : 'No messages yet';

        return Container(
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.55)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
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
              const ConvoLogo(size: 72, showTitle: true),
              const SizedBox(height: 12),
              Text(
                'Hello, ${currentUser.name}!',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              if (currentUser.formattedUsername.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  currentUser.formattedUsername,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Select a conversation on the left or search by @username to start chatting in real time.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onSearchTap,
                icon: const Icon(Icons.person_search_rounded),
                label: const Text('Find by @username'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
