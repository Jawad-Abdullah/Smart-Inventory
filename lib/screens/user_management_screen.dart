import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/user_management_provider.dart';
import 'package:smart_inventory/widgets/confirm_dialog.dart';
import 'package:smart_inventory/widgets/empty_view.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final user = context.read<AuthProvider>().currentUser;
      final userId = user?.id;
      if (user?.role == 'Admin' && userId != null) {
        context.read<UserManagementProvider>().loadUsers(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final actor = context.watch<AuthProvider>().currentUser;
    if (actor?.role != 'Admin' || actor?.id == null) {
      return const Scaffold(
        body: Center(child: Text('Administrator access is required.')),
      );
    }
    final actorId = actor!.id!;
    return Scaffold(
      appBar: AppBar(title: const Text('Manage users')),
      body: Selector<UserManagementProvider,
          ({List<User> users, bool loading, String? error})>(
        selector: (_, provider) => (
          users: provider.users,
          loading: provider.loading,
          error: provider.error,
        ),
        builder: (context, state, _) {
          final provider = context.read<UserManagementProvider>();
          if (state.loading && state.users.isEmpty) {
            return const LoadingView(message: 'Loading users...');
          }
          if (state.error != null && state.users.isEmpty) {
            return ErrorView(
              message: state.error!,
              onRetry: () => provider.loadUsers(actorId),
            );
          }
          if (state.users.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => provider.loadUsers(actorId),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(
                    height: 320,
                    child: EmptyView(
                      icon: Icons.people_outline,
                      message: 'No users found',
                    ),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [
              if (state.loading) const LinearProgressIndicator(),
              if (state.error != null)
                MaterialBanner(
                  content: Text(state.error!),
                  actions: [
                    TextButton(
                      onPressed: () => provider.loadUsers(actorId),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => provider.loadUsers(actorId),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: state.users.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final user = state.users[index];
                      return _UserTile(
                        user: user,
                        isCurrentUser: user.id == actorId,
                        onRoleSelected: (role) => _confirmRoleChange(
                          actorId: actorId,
                          user: user,
                          role: role,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmRoleChange({
    required int actorId,
    required User user,
    required String role,
  }) async {
    final targetId = user.id;
    if (targetId == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: 'Change user role?',
        message: 'Change ${user.name} from ${user.role} to $role?',
        confirmLabel: 'Change role',
        onConfirm: () {},
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final provider = context.read<UserManagementProvider>();
    final changed = await provider.changeRole(
      actorUserId: actorId,
      targetUserId: targetId,
      role: role,
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          changed ? 'Role updated' : provider.error ?? 'Unable to update role',
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.isCurrentUser,
    required this.onRoleSelected,
  });

  final User user;
  final bool isCurrentUser;
  final ValueChanged<String> onRoleSelected;

  @override
  Widget build(BuildContext context) {
    final isAdmin = user.role == 'Admin';
    final colorScheme = Theme.of(context).colorScheme;
    final roleColor = isAdmin ? colorScheme.primary : colorScheme.tertiary;
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Text(_initials(user.name))),
        title: Text(user.name),
        subtitle: Text(user.email),
        trailing: isCurrentUser
            ? Chip(
                label: Text(user.role),
                side: BorderSide(color: roleColor),
                labelStyle: TextStyle(
                  color: roleColor,
                  fontWeight: FontWeight.w600,
                ),
              )
            : PopupMenuButton<String>(
                tooltip: 'Change role',
                onSelected: onRoleSelected,
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    value: isAdmin ? 'Staff' : 'Admin',
                    child: Text('Change to ${isAdmin ? 'Staff' : 'Admin'}'),
                  ),
                ],
                child: Chip(
                  label: Text(user.role),
                  side: BorderSide(color: roleColor),
                  labelStyle: TextStyle(
                    color: roleColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words.first.isEmpty) {
      return '?';
    }
    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }
    return '${words.first.substring(0, 1)}'
            '${words.last.substring(0, 1)}'
        .toUpperCase();
  }
}
