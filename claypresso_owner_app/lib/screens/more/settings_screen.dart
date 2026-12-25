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
  final _upiIdCtrl = TextEditingController();
  final _upiNameCtrl = TextEditingController(text: 'Claypresso');
  final _whatsappCtrl = TextEditingController();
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
    _upiIdCtrl.dispose();
    _upiNameCtrl.dispose();
    _whatsappCtrl.dispose();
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
      _upiIdCtrl.text = s['upi_id']?.toString() ?? '';
      _upiNameCtrl.text = s['upi_payee_name']?.toString() ?? 'Claypresso';
      _whatsappCtrl.text = s['whatsapp_number']?.toString() ?? '';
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
      'upi_id': _upiIdCtrl.text.trim(),
      'upi_payee_name': _upiNameCtrl.text.trim().isEmpty
          ? 'Claypresso'
          : _upiNameCtrl.text.trim(),
      'whatsapp_number': _whatsappCtrl.text.trim(),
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
                const SizedBox(height: 16),
                ClayCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Direct UPI Payments (₹0 Fees)',
                          style: ClayTheme.display(17)),
                      const SizedBox(height: 4),
                      Text(
                        'Customers see your UPI QR code & ID right after placing an order. Confirm payments from the Orders tab.',
                        style: ClayTheme.body(12, color: ClayTheme.textMuted, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _upiIdCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Your UPI ID',
                          hintText: 'e.g. claypresso@oksbi',
                          prefixIcon: Icon(Icons.qr_code_2_rounded,
                              color: ClayTheme.warmBrown, size: 20),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _upiNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Payee Name',
                          hintText: 'Claypresso',
                          prefixIcon: Icon(Icons.storefront_outlined,
                              color: ClayTheme.warmBrown, size: 20),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _whatsappCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'WhatsApp Number (with 91)',
                          hintText: 'e.g. 919876543210',
                          prefixIcon: Icon(Icons.chat_outlined,
                              color: ClayTheme.warmBrown, size: 20),
                        ),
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
