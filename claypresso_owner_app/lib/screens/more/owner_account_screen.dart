import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';

class OwnerAccountScreen extends StatefulWidget {
  const OwnerAccountScreen({super.key});

  @override
  State<OwnerAccountScreen> createState() => _OwnerAccountScreenState();
}

class _OwnerAccountScreenState extends State<OwnerAccountScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final res = await ApiService.instance.getOwnerAccount();
    if (!mounted) return;
    if (res.success && res.data is Map) {
      final d = res.data as Map;
      _nameCtrl.text = d['name']?.toString() ?? '';
      _emailCtrl.text = d['email']?.toString() ?? '';
      _phoneCtrl.text = d['phone']?.toString() ?? '';
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final res = await ApiService.instance.updateOwnerAccount({
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim().toLowerCase(),
      'phone': _phoneCtrl.text.trim(),
      if (_curPassCtrl.text.isNotEmpty) 'currentPassword': _curPassCtrl.text,
      if (_newPassCtrl.text.isNotEmpty) 'newPassword': _newPassCtrl.text,
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (res.success) {
      _curPassCtrl.clear();
      _newPassCtrl.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.success ? 'Owner login updated!' : (res.error ?? 'Failed'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Owner Account')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ClayCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(labelText: 'Full Name')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _emailCtrl,
                          decoration: const InputDecoration(labelText: 'Login Email')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _phoneCtrl,
                          decoration: const InputDecoration(labelText: 'Phone / WhatsApp')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _curPassCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                              labelText: 'Current Password (for email/password change)')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _newPassCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(
                              labelText: 'New Password (optional, 8+ chars)')),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving...' : 'Save Owner Login'),
                  ),
                ),
              ],
            ),
    );
  }
}
