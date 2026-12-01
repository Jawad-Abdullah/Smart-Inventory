import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/validators.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/widgets/admin_only.dart';
import 'package:smart_inventory/widgets/app_text_field.dart';
import 'package:smart_inventory/widgets/confirm_dialog.dart';
import 'package:smart_inventory/widgets/empty_view.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';
import 'package:smart_inventory/widgets/status_badge.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CategoryProvider>().loadCategories();
      }
    });
  }

  Future<void> _showCategoryDialog({Category? category}) async {
    final provider = context.read<CategoryProvider>();
    provider.clearError();
    await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryFormDialog(
        category: category,
        onSave: (name) async {
          if (category == null) {
            return provider.add(name);
          }
          final id = category.id;
          if (id == null) {
            return false;
          }
          return provider.update(id, name);
        },
        getError: () => provider.error,
      ),
    );
  }

  Future<void> _confirmDelete(Category category) async {
    final id = category.id;
    if (id == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: 'Delete category?',
        message: 'Delete "${category.name}"? This cannot be undone.',
        confirmLabel: 'Delete',
        onConfirm: () {},
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final provider = context.read<CategoryProvider>();
    final deleted = await provider.delete(id);
    if (!mounted) {
      return;
    }
    final message = deleted
        ? '"${category.name}" deleted'
        : provider.error ?? 'Unable to delete category';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoryProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage categories'),
        actions: [
          AdminOnly(
            child: IconButton(
              tooltip: 'Add category',
              onPressed: () => _showCategoryDialog(),
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
      body: _buildBody(provider, isAdmin),
    );
  }

  Widget _buildBody(CategoryProvider provider, bool isAdmin) {
    if (provider.loading && provider.list.isEmpty) {
      return const LoadingView(message: 'Loading categories...');
    }
    if (provider.error != null && provider.list.isEmpty) {
      return ErrorView(
        message: provider.error!,
        onRetry: provider.loadCategories,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadCategories,
      child: provider.list.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.65,
                  child: const EmptyView(
                    icon: Icons.category_outlined,
                    message: 'No categories yet',
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount:
                  provider.list.length + (provider.error == null ? 0 : 1),
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (provider.error != null && index == 0) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.error_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(provider.error!),
                      trailing: IconButton(
                        tooltip: 'Retry',
                        onPressed: provider.loadCategories,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  );
                }
                final categoryIndex = index - (provider.error == null ? 0 : 1);
                final category = provider.list[categoryIndex];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          Theme.of(context).colorScheme.secondaryContainer,
                      child: const Icon(Icons.category_outlined),
                    ),
                    title: Text(category.name),
                    subtitle: Text(
                      '${category.productCount} '
                      '${category.productCount == 1 ? 'product' : 'products'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusBadge(
                          text: category.productCount == 0 ? 'Empty' : 'In use',
                          color: category.productCount == 0
                              ? Theme.of(context).colorScheme.secondary
                              : Theme.of(context).colorScheme.primary,
                        ),
                        if (isAdmin) ...[
                          const SizedBox(width: 8),
                          AdminOnly(
                            child: PopupMenuButton<String>(
                              tooltip: 'Category actions',
                              onSelected: (action) {
                                if (action == 'edit') {
                                  _showCategoryDialog(category: category);
                                } else {
                                  _confirmDelete(category);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CategoryFormDialog extends StatefulWidget {
  const _CategoryFormDialog({
    required this.onSave,
    required this.getError,
    this.category,
  });

  final Category? category;
  final Future<bool> Function(String name) onSave;
  final String? Function() getError;

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.category?.name ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) {
      return;
    }
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    final saved = await widget.onSave(_controller.text);
    if (!mounted) {
      return;
    }
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _errorMessage = widget.getError();
      });
    }
  }

  String? _validateName(String? value) {
    final requiredError = Validators.required(value, 'Category name');
    if (requiredError != null) {
      return requiredError;
    }
    final length = value!.trim().length;
    if (length < 2 || length > 30) {
      return 'Enter 2 to 30 characters';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.category == null ? 'Add category' : 'Edit category',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: 'Category name',
              controller: _controller,
              textInputAction: TextInputAction.done,
              validator: _validateName,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
