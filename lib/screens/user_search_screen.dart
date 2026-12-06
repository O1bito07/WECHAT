import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../widgets/user_tile.dart';
import 'chat_screen.dart';

/// Dedicated User Search screen for finding registered WECHAT users by unique
/// `@username` (with or without the `@` prefix).
class UserSearchScreen extends StatefulWidget {
  static const String routeName = '/search';

  final bool embedded;
  final ValueChanged<UserModel>? onUserSelected;

  const UserSearchScreen({
    super.key,
    this.embedded = false,
    this.onUserSelected,
  });

  @override
  State<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  final _searchController = TextEditingController();
  final _firestoreService = FirestoreService();

  Timer? _debounce;
  String _query = '';
  bool _isLoading = false;
  String? _error;
  List<UserModel> _results = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    setState(() {
      _query = trimmed;
      _error = null;
    });

    if (trimmed.isEmpty) {
      setState(() {
        _isLoading = false;
        _results = const [];
      });
      return;
    }

    setState(() => _isLoading = true);
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      try {
        final users = await _firestoreService.searchUsersByUsername(
          trimmed,
          currentUid: currentUid,
        );
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _results = users;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _error = 'Search failed: $e';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final theme = Theme.of(context);

    final body = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  autofocus: !widget.embedded,
                  onChanged: _onQueryChanged,
                  decoration: InputDecoration(
                    hintText: 'Search by @username (e.g. @adi_123 or adi_123)',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              _onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: _buildResults(theme, currentUid),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Find by Username')),
      body: body,
    );
  }

  Widget _buildResults(ThemeData theme, String currentUid) {
    if (_query.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.alternate_email_rounded,
                size: 48,
                color: theme.colorScheme.primary.withValues(alpha: 0.75),
              ),
              const SizedBox(height: 12),
              Text(
                'Search by unique username',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Type a username with or without @ to start a conversation.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_search_rounded,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                'No user found.',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'No registered user matched "$_query".',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final user = _results[index];
        return Card(
          child: UserTile(
            user: user,
            subtitle: user.formattedUsername.isNotEmpty
                ? user.formattedUsername
                : user.email,
            onTap: () {
              if (widget.onUserSelected != null) {
                widget.onUserSelected!(user);
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChatScreen(
                    currentUid: currentUid,
                    peerUser: user,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
