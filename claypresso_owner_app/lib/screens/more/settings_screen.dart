import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';

class StoreSettingsScreen extends StatefulWidget {
  const StoreSettingsScreen({super.key});

  @override
  State<StoreSettingsScreen> createState() => _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends State<StoreSettingsScreen> {
  bool _loading = true;
  bool _saving = false;
  final _freeShipCtrl = TextEditingController(text: '500');
  final _shipFeeCtrl = TextEditingController(text: '60');
  final _bannerCtrl = TextEditingController();
  final _prodDaysCtrl = TextEditingController(text: '3-5 business days');
  String _status = 'ACCEPTING_ORDERS';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _freeShipCtrl.dispose();
    _shipFeeCtrl.dispose();
    _bannerCtrl.dispose();
    _prodDaysCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final res = await ApiService.instance.getSettings();
    if (!mounted) return;
    if (res.success && res.data is Map) {
      final s = res.data as Map;
      _freeShipCtrl.text = s['free_shipping_threshold']?.toString() ?? '500';
      _shipFeeCtrl.text =
          (s['standard_shipping_rate'] ?? s['standard_shipping_fee'] ?? '60').toString();
      _bannerCtrl.text = s['announcement_text']?.toString() ?? '';
      _prodDaysCtrl.text = s['default_production_days']?.toString() ?? '3-5 business days';
      final st = s['operating_status']?.toString();
      if (st != null && ['ACCEPTING_ORDERS', 'HIGH_DEMAND', 'ON_HIATUS'].contains(st)) {
        _status = st;
      }
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final res = await ApiService.instance.saveSettings({
      'operating_status': _status,
      'free_shipping_threshold': _freeShipCtrl.text.trim(),
      'standard_shipping_rate': _shipFeeCtrl.text.trim(),
      'default_production_days': _prodDaysCtrl.text.trim(),
      'announcement_text': _bannerCtrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.success ? 'Store settings saved!' : (res.error ?? 'Failed'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Store Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ClayCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Studio Status'),
                        items: const [
                          DropdownMenuItem(
                              value: 'ACCEPTING_ORDERS', child: Text('Accepting Orders')),
                          DropdownMenuItem(value: 'HIGH_DEMAND', child: Text('High Demand')),
                          DropdownMenuItem(value: 'ON_HIATUS', child: Text('On Studio Break')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _freeShipCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Free Shipping Above (₹)'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _shipFeeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Standard Shipping Fee (₹)'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _prodDaysCtrl,
                        decoration: const InputDecoration(labelText: 'Made-to-Order Time'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _bannerCtrl,
                        decoration: const InputDecoration(labelText: 'Top Banner Announcement'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving...' : 'Save Store Settings'),
                  ),
                ),
              ],
            ),
    );
  }
}
