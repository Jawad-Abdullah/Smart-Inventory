import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/providers/auth_provider.dart';

class AdminOnly extends StatelessWidget {
  const AdminOnly({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().currentUser?.role == 'Admin';
    return isAdmin ? child : const SizedBox.shrink();
  }
}
