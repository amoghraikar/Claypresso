import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/clay_widgets.dart';

class MoreTab extends StatelessWidget {
  final VoidCallback onSignOut;
  const MoreTab({super.key, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final user = ApiService.instance.currentUser;
    final displayName =
        '${user?['firstName'] ?? user?['name'] ?? 'Studio Owner'} ${user?['lastName'] ?? ''}'
            .trim();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClayCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: ClayTheme.peach,
                ),
                alignment: Alignment.center,
                child: Text(
                  (displayName.isNotEmpty ? displayName[0] : 'O').toUpperCase(),
                  style: ClayTheme.display(22, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, style: ClayTheme.display(18)),
                    const SizedBox(height: 2),
                    Text(
                      user?['email']?.toString() ?? '',
                      style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown),
                    ),
                  ],
                ),
              ),
              const ClayPill(
                label: 'OWNER',
                bg: ClayTheme.peach,
                fg: ClayTheme.espresso,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('SHOP',
              style: ClayTheme.body(11,
                  weight: FontWeight.w700, color: ClayTheme.textMuted, letterSpacing: 1.0)),
        ),
        ClayCard(
          child: Column(
            children: [
              _tile(context, Icons.local_offer_outlined, 'Discounts & Coupons',
                  'View and create promo codes', () => _open(context, const _DiscountsScreen())),
              const Divider(),
              _tile(context, Icons.rate_review_outlined, 'Customer Reviews',
                  'Approve or reject reviews', () => _open(context, const _ReviewsScreen())),
              const Divider(),
              _tile(context, Icons.people_outline_rounded, 'Customers',
                  'View buyers and spending', () => _open(context, const _CustomersScreen())),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('STUDIO & SECURITY',
              style: ClayTheme.body(11,
                  weight: FontWeight.w700, color: ClayTheme.textMuted, letterSpacing: 1.0)),
        ),
        ClayCard(
          child: Column(
            children: [
              _tile(context, Icons.store_outlined, 'Store Settings',
                  'Shipping rates, status & banner', () => _open(context, const _SettingsScreen())),
              const Divider(),
              _tile(context, Icons.key_outlined, 'My Owner Account',
                  'Change email, name & password', () => _open(context, const _OwnerAccountScreen())),
              const Divider(),
              _tile(context, Icons.group_add_outlined, 'Studio Team',
                  'Add or remove co-owners', () => _open(context, const _TeamScreen())),
              const Divider(),
              _tile(context, Icons.dns_outlined, 'Server URL',
                  ApiService.instance.baseUrl, () => _editServerUrl(context)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: ClayTheme.danger,
              side: const BorderSide(color: ClayTheme.danger, width: 1.3),
            ),
            onPressed: () async {
              await ApiService.instance.logout();
              onSignOut();
            },
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign Out'),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Image.asset('assets/logo.png', height: 24, opacity: const AlwaysStoppedAnimation(0.55)),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: ClayTheme.cream,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: ClayTheme.warmBrown, size: 20),
      ),
      title: Text(title, style: ClayTheme.body(14, weight: FontWeight.w700)),
      subtitle: Text(subtitle, style: ClayTheme.body(12, color: ClayTheme.textMuted)),
      trailing: const Icon(Icons.chevron_right_rounded, color: ClayTheme.textMuted),
      onTap: onTap,
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _editServerUrl(BuildContext context) async {
    final ctrl = TextEditingController(text: ApiService.instance.baseUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ClayTheme.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Store Server URL', style: ClayTheme.display(20)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'http://127.0.0.1:3000'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
    if (updated != null && updated.trim().isNotEmpty) {
      await ApiService.instance.setBaseUrl(updated);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server URL set to ${ApiService.instance.baseUrl}')),
        );
      }
    }
  }
}

// ── DISCOUNTS ───────────────────────────────────────────────────────────────
class _DiscountsScreen extends StatefulWidget {
  const _DiscountsScreen();

  @override
  State<_DiscountsScreen> createState() => _DiscountsScreenState();
}

class _DiscountsScreenState extends State<_DiscountsScreen> {
  bool _loading = true;
  List<dynamic> _discounts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.instance.getDiscounts();
    if (!mounted) return;
    setState(() {
      _discounts = res.data is List ? res.data as List<dynamic> : [];
      _loading = false;
    });
  }

  Future<void> _createDialog() async {
    final codeCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '10');
    final minCtrl = TextEditingController(text: '300');
    String type = 'PERCENTAGE';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: ClayTheme.ivory,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text('New Coupon', style: ClayTheme.display(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Code (e.g. FESTIVE10)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: const [
                  DropdownMenuItem(value: 'PERCENTAGE', child: Text('Percentage (%)')),
                  DropdownMenuItem(value: 'FIXED', child: Text('Flat Rupee (₹)')),
                ],
                onChanged: (v) {
                  if (v != null) setD(() => type = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: valueCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Value'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: minCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Min Order (₹)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final res = await ApiService.instance.createDiscount({
                  'code': codeCtrl.text.trim().toUpperCase(),
                  'type': type,
                  'value': double.tryParse(valueCtrl.text.trim()) ?? 0,
                  'minimumOrderValue': double.tryParse(minCtrl.text.trim()) ?? 0,
                  'active': true,
                });
                if (!ctx.mounted) return;
                if (res.success) {
                  Navigator.pop(ctx, true);
                } else {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(res.error ?? 'Failed')),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discounts & Coupons')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: ClayTheme.espresso,
        foregroundColor: ClayTheme.ivory,
        shape: const StadiumBorder(),
        onPressed: _createDialog,
        child: const Icon(Icons.add_rounded),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
          : ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _discounts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final d = _discounts[idx] as Map<String, dynamic>;
                final label = d['type'] == 'PERCENTAGE'
                    ? '${d['value']}% OFF'
                    : '₹${d['value']} OFF';
                return ClayCard(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d['code']?.toString() ?? '',
                              style: ClayTheme.display(17, weight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                            '$label • Min ₹${d['minimumOrderValue'] ?? 0} • Used: ${d['usedCount'] ?? 0}',
                            style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown),
                          ),
                        ],
                      ),
                      ClayPill.forOrderStatus(d['active'] == true ? 'ACTIVE' : 'OFF'),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// ── REVIEWS ─────────────────────────────────────────────────────────────────
class _ReviewsScreen extends StatefulWidget {
  const _ReviewsScreen();

  @override
  State<_ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<_ReviewsScreen> {
  bool _loading = true;
  List<dynamic> _reviews = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.instance.getReviews();
    if (!mounted) return;
    setState(() {
      _reviews = res.data is List ? res.data as List<dynamic> : [];
      _loading = false;
    });
  }

  Future<void> _setStatus(String id, String status) async {
    final res = await ApiService.instance.moderateReview(id, status);
    if (res.success) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Reviews')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
          : ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _reviews.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final r = _reviews[idx] as Map<String, dynamic>;
                return ClayCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '${r['authorName'] ?? ''} • ${r['rating'] ?? 5}★',
                              style: ClayTheme.body(13.5, weight: FontWeight.w700),
                            ),
                          ),
                          ClayPill.forOrderStatus(r['status']?.toString() ?? 'PENDING'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(r['productName']?.toString() ?? '',
                          style: ClayTheme.body(12, color: ClayTheme.textMuted)),
                      const SizedBox(height: 6),
                      Text(r['content']?.toString() ?? '', style: ClayTheme.body(13, height: 1.4)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _setStatus(r['id'].toString(), 'REJECTED'),
                            child: const Text('Reject', style: TextStyle(color: ClayTheme.danger)),
                          ),
                          const SizedBox(width: 6),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: ClayTheme.success),
                            onPressed: () => _setStatus(r['id'].toString(), 'APPROVED'),
                            child: const Text('Approve'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// ── CUSTOMERS ───────────────────────────────────────────────────────────────
class _CustomersScreen extends StatefulWidget {
  const _CustomersScreen();

  @override
  State<_CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<_CustomersScreen> {
  bool _loading = true;
  List<dynamic> _customers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.instance.getCustomers();
    if (!mounted) return;
    final data = res.data;
    setState(() {
      _customers = data is Map && data['customers'] is List
          ? data['customers'] as List<dynamic>
          : [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
          : _customers.isEmpty
              ? Center(
                  child: Text('No customers yet.',
                      style: ClayTheme.body(13.5, color: ClayTheme.textMuted)))
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: _customers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final c = _customers[idx] as Map<String, dynamic>;
                    return ClayCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: ClayTheme.cream,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              ((c['name']?.toString() ?? 'C').isNotEmpty
                                      ? (c['name']?.toString() ?? 'C')[0]
                                      : 'C')
                                  .toUpperCase(),
                              style: ClayTheme.display(17, weight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c['name']?.toString() ?? '',
                                    style: ClayTheme.body(14, weight: FontWeight.w700)),
                                Text('${c['email'] ?? ''}\n${c['phone'] ?? ''}',
                                    style: ClayTheme.body(12, color: ClayTheme.textMuted)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('₹${c['totalSpend'] ?? 0}',
                                  style: ClayTheme.display(16, weight: FontWeight.w700)),
                              Text('${c['orderCount'] ?? 0} orders',
                                  style: ClayTheme.body(11.5, color: ClayTheme.textMuted)),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

// ── STORE SETTINGS ──────────────────────────────────────────────────────────
class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen();

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<_SettingsScreen> {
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
      if (st != null &&
          ['ACCEPTING_ORDERS', 'HIGH_DEMAND', 'ON_HIATUS'].contains(st)) {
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

// ── OWNER ACCOUNT ───────────────────────────────────────────────────────────
class _OwnerAccountScreen extends StatefulWidget {
  const _OwnerAccountScreen();

  @override
  State<_OwnerAccountScreen> createState() => _OwnerAccountScreenState();
}

class _OwnerAccountScreenState extends State<_OwnerAccountScreen> {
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

// ── STUDIO TEAM ─────────────────────────────────────────────────────────────
class _TeamScreen extends StatefulWidget {
  const _TeamScreen();

  @override
  State<_TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<_TeamScreen> {
  bool _loading = true;
  List<dynamic> _team = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.instance.getTeam();
    if (!mounted) return;
    setState(() {
      _team = res.data is List ? res.data as List<dynamic> : [];
      _loading = false;
    });
  }

  Future<void> _addMember() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ClayTheme.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Add Co-Owner', style: ClayTheme.display(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name')),
            const SizedBox(height: 10),
            TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 10),
            TextField(
                controller: passCtrl,
                decoration: const InputDecoration(labelText: 'Password (8+ chars)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final res = await ApiService.instance.addTeamMember({
                'name': nameCtrl.text.trim(),
                'email': emailCtrl.text.trim().toLowerCase(),
                'password': passCtrl.text,
              });
              if (!ctx.mounted) return;
              if (res.success) {
                Navigator.pop(ctx, true);
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(res.error ?? 'Failed')),
                );
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final currentId = ApiService.instance.currentUser?['id'];
    return Scaffold(
      appBar: AppBar(title: const Text('Studio Team')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: ClayTheme.espresso,
        foregroundColor: ClayTheme.ivory,
        shape: const StadiumBorder(),
        onPressed: _addMember,
        child: const Icon(Icons.person_add_rounded),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
          : ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _team.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final m = _team[idx] as Map<String, dynamic>;
                final isYou = m['id'] == currentId;
                return ClayCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: ClayTheme.peach,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          ((m['name']?.toString() ?? 'A').isNotEmpty
                                  ? (m['name']?.toString() ?? 'A')[0]
                                  : 'A')
                              .toUpperCase(),
                          style: ClayTheme.display(16, weight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m['name'] ?? ''}${isYou ? ' (You)' : ''}',
                              style: ClayTheme.body(14, weight: FontWeight.w700),
                            ),
                            Text(m['email']?.toString() ?? '',
                                style: ClayTheme.body(12, color: ClayTheme.textMuted)),
                          ],
                        ),
                      ),
                      if (!isYou)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: ClayTheme.danger),
                          onPressed: () async {
                            final res = await ApiService.instance
                                .removeTeamMember(m['id'].toString());
                            if (res.success) _load();
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
