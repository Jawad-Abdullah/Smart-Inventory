import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/screens/login_screen.dart';
import 'package:smart_inventory/screens/categories_screen.dart';
import 'package:smart_inventory/screens/change_password_screen.dart';
import 'package:smart_inventory/screens/user_management_screen.dart';
import 'package:smart_inventory/widgets/admin_only.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoggingOut = false;
  bool _isGeneratingSamples = false;
  bool _isDeletingSamples = false;

  Future<void> _changePassword() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const ChangePasswordScreen(),
      ),
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed successfully')),
      );
    }
  }

  Future<void> _generateSamples() async {
    setState(() => _isGeneratingSamples = true);
    final provider = context.read<ProductProvider>();
    final count = await provider.generateSampleProducts();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count == null
              ? provider.error ?? 'Unable to generate sample products'
              : 'Generated $count sample products',
        ),
      ),
    );
    setState(() => _isGeneratingSamples = false);
  }

  Future<void> _deleteSamples() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete sample products?'),
        content: const Text(
          'This will hide all products whose names start with "Sample".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isDeletingSamples = true);
    final provider = context.read<ProductProvider>();
    final count = await provider.deleteSampleProducts();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count == null
              ? provider.error ?? 'Unable to delete sample products'
              : 'Deleted $count sample products',
        ),
      ),
    );
    setState(() => _isDeletingSamples = false);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isLoggingOut = true);
    try {
      await context.read<AuthProvider>().logout();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to log out: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) {
      return const Center(child: Text('Profile is unavailable.'));
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: _ProfileDetails(
            user: user,
            onLogout: _logout,
            isLoggingOut: _isLoggingOut,
            onGenerateSamples: _generateSamples,
            onDeleteSamples: _deleteSamples,
            isGeneratingSamples: _isGeneratingSamples,
            isDeletingSamples: _isDeletingSamples,
            onChangePassword: _changePassword,
          ),
        ),
      ),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({
    required this.user,
    required this.onLogout,
    required this.isLoggingOut,
    required this.onGenerateSamples,
    required this.onDeleteSamples,
    required this.isGeneratingSamples,
    required this.isDeletingSamples,
    required this.onChangePassword,
  });

  final User user;
  final VoidCallback onLogout;
  final bool isLoggingOut;
  final VoidCallback onGenerateSamples;
  final VoidCallback onDeleteSamples;
  final bool isGeneratingSamples;
  final bool isDeletingSamples;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    final isAdmin = user.role == 'Admin';
    final roleColor = isAdmin ? Colors.indigo : Colors.teal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.person_outline,
            size: 40,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          user.name,
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(user.email, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Center(
          child: Chip(
            label: Text(user.role),
            backgroundColor: roleColor.withOpacity(0.14),
            side: BorderSide(color: roleColor),
            labelStyle: TextStyle(
              color: roleColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Center(
          child: AdminOnly(
            child: Text(
              'Admin tools',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change password'),
            subtitle: const Text('Update your account password'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onChangePassword,
          ),
        ),
        const SizedBox(height: 12),
        AdminOnly(
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Manage users'),
              subtitle: const Text('View users and change their roles'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const UserManagementScreen(),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        AdminOnly(
          child: Column(
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.playlist_add),
                  title: const Text('Generate 200 sample products'),
                  subtitle: const Text(
                    'Add random products across existing categories',
                  ),
                  trailing: isGeneratingSamples
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: isGeneratingSamples ? null : onGenerateSamples,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: const Text('Delete sample products'),
                  subtitle: const Text('Hide generated products'),
                  trailing: isDeletingSamples
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: isDeletingSamples ? null : onDeleteSamples,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Manage categories'),
            subtitle: const Text('View and organize product categories'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CategoriesScreen(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: isLoggingOut ? null : onLogout,
          icon: isLoggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout),
          label: Text(isLoggingOut ? 'Logging out...' : 'Log out'),
        ),
      ],
    );
  }
}
