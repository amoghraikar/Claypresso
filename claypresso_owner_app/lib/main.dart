import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.instance.init();
  runApp(const ClaypressoOwnerApp());
}

class ClaypressoOwnerApp extends StatelessWidget {
  const ClaypressoOwnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Claypresso Seller',
      debugShowCheckedModeBanner: false,
      theme: ClayTheme.lightTheme(),
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  bool _checking = true;
  bool _authenticated = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final token = ApiService.instance.token;
    if (token == null || token.isEmpty) {
      setState(() {
        _authenticated = false;
        _checking = false;
      });
      return;
    }

    final res = await ApiService.instance.getMe();
    if (!mounted) return;
    if (res.success && res.data is Map<String, dynamic> && res.data['role'] == 'ADMIN') {
      await ApiService.instance.saveSession(token, res.data as Map<String, dynamic>);
      setState(() {
        _authenticated = true;
        _checking = false;
      });
    } else if (res.statusCode == 0) {
      setState(() {
        _authenticated = true;
        _checking = false;
      });
    } else {
      await ApiService.instance.clearSession();
      setState(() {
        _authenticated = false;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Scaffold(
        backgroundColor: ClayTheme.ivory,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/logo.png', height: 48, fit: BoxFit.contain),
              const SizedBox(height: 20),
              const CircularProgressIndicator(color: ClayTheme.warmBrown),
            ],
          ),
        ),
      );
    }

    if (!_authenticated) {
      return AuthScreen(
        onAuthenticated: () => setState(() => _authenticated = true),
      );
    }

    return HomeShell(
      onSignOut: () => setState(() => _authenticated = false),
    );
  }
}
