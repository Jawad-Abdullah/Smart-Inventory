import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/dashboard_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/user_management_provider.dart';
import 'package:smart_inventory/services/backup_service.dart';
import 'package:smart_inventory/widgets/confirm_dialog.dart';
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
  bool _isBackingUp = false;
  bool _isRestoringBackup = false;

  Future<void> _createBackup() async {
    if (_isBackingUp || _isRestoringBackup) {
      return;
    }
    setState(() => _isBackingUp = true);
    try {
      await BackupService().createAndShareBackup();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database backup is ready to share')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to back up database: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBackingUp = false);
      }
    }
  }

  Future<void> _restoreBackup() async {
    if (_isRestoringBackup || _isBackingUp) {
      return;
    }
    final FilePickerResult? selectedFile;
    try {
      selectedFile = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['db', 'sqlite', 'sqlite3'],
        allowMultiple: false,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to select a backup file: $error')),
        );
      }
      return;
    }
    if (selectedFile == null || !mounted) {
      return;
    }
    final filePath = selectedFile.files.single.path;
    if (filePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The selected file could not be opened')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const ConfirmDialog(
        title: 'Restore database?',
        message: 'Current inventory and user data will be replaced by this '
            'backup. You will be signed out after the restore.',
        confirmLabel: 'Restore',
        onConfirm: _noop,
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final actorId = context.read<AuthProvider>().currentUser?.id;
    if (actorId == null) {
      return;
    }
    final productProvider = context.read<ProductProvider>();
    final categoryProvider = context.read<CategoryProvider>();
    final historyProvider = context.read<HistoryProvider>();
    final dashboardProvider = context.read<DashboardProvider>();
    final userManagementProvider = context.read<UserManagementProvider>();
    final authProvider = context.read<AuthProvider>();
    setState(() => _isRestoringBackup = true);
    try {
      await BackupService().restoreFromFile(filePath);
      await Future.wait([
        productProvider.loadProducts(),
        categoryProvider.loadCategories(),
        historyProvider.refresh(),
        dashboardProvider.refresh(),
        userManagementProvider.loadUsers(actorId),
      ]);
      await authProvider.logout();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } on BackupServiceException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to restore database: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRestoringBackup = false);
      }
    }
  }

  static void _noop() {}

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
    if (_isGeneratingSamples) {
      return;
    }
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
    if (_isDeletingSamples) {
      return;
    }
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
    if (_isLoggingOut) {
      return;
    }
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
            onCreateBackup: _createBackup,
            onRestoreBackup: _restoreBackup,
            isBackingUp: _isBackingUp,
            isRestoringBackup: _isRestoringBackup,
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
    required this.onCreateBackup,
    required this.onRestoreBackup,
    required this.isBackingUp,
    required this.isRestoringBackup,
  });

  final User user;
  final VoidCallback onLogout;
  final bool isLoggingOut;
  final VoidCallback onGenerateSamples;
  final VoidCallback onDeleteSamples;
  final bool isGeneratingSamples;
  final bool isDeletingSamples;
  final VoidCallback onChangePassword;
  final VoidCallback onCreateBackup;
  final VoidCallback onRestoreBackup;
  final bool isBackingUp;
  final bool isRestoringBackup;

  @override
  Widget build(BuildContext context) {
    final isAdmin = user.role == 'Admin';
    final colorScheme = Theme.of(context).colorScheme;
    final roleColor = isAdmin ? colorScheme.primary : colorScheme.tertiary;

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
            backgroundColor: roleColor.withAlpha(36),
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
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Settings',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<ThemeMode>(
              value: context.watch<ThemeProvider>().themeMode,
              decoration: const InputDecoration(
                labelText: 'Theme',
                border: InputBorder.none,
              ),
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text('System'),
                ),
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: Text('Light'),
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: Text('Dark'),
                ),
              ],
              onChanged: (mode) {
                if (mode != null) {
                  context.read<ThemeProvider>().setThemeMode(mode);
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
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
          child: Column(
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Backup database'),
                  subtitle: const Text('Share an offline database copy'),
                  trailing: isBackingUp
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap:
                      isBackingUp || isRestoringBackup ? null : onCreateBackup,
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: const Text('Restore from backup'),
                  subtitle: const Text('Replace local data from a backup file'),
                  trailing: isRestoringBackup
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap:
                      isRestoringBackup || isBackingUp ? null : onRestoreBackup,
                ),
              ),
            ],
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
