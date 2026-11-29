import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/screens/home_screen.dart';
import 'package:smart_inventory/screens/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final auth = context.read<AuthProvider>();
    await auth.tryAutoLogin();
    if (!mounted) {
      return;
    }

    final destination =
        auth.currentUser == null ? const LoginScreen() : const HomeScreen();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(appName),
          ],
        ),
      ),
    );
  }
}
