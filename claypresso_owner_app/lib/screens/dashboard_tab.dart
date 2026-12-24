import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/clay_widgets.dart';

class DashboardTab extends StatefulWidget {
  final void Function(int tabIndex) onNavigateTab;
  const DashboardTab({super.key, required this.onNavigateTab});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _metrics = {};
  List<dynamic> _recentOrders = [];
  List<dynamic> _lowStock = [];
  bool _isDefaultEmail = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final results = await Future.wait([
      ApiService.instance.getDashboard(),
      ApiService.instance.getOrders(),
      ApiService.instance.getOwnerAccount(),
    ]);

    if (!mounted) return;
    final dashRes = results[0];
    final ordersRes = results[1];
    final accountRes = results[2];

    if (!dashRes.success) {
      setState(() {
        _error = dashRes.error;
        _loading = false;
      });
      return;
    }

    final dashData = dashRes.data as Map<String, dynamic>? ?? {};
    final allOrders = ordersRes.data is List ? ordersRes.data as List<dynamic> : [];
    final accData = accountRes.data is Map<String, dynamic>
        ? accountRes.data as Map<String, dynamic>
        : {};

    setState(() {
      _metrics = (dashData['metrics'] as Map<String, dynamic>?) ?? {};
      _lowStock = (dashData['lowStockProducts'] as List<dynamic>?) ?? [];
      _recentOrders = allOrders.take(5).toList();
      _isDefaultEmail = accData['isDefaultEmail'] == true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userName = (ApiService.instance.currentUser?['firstName'] ??
            ApiService.instance.currentUser?['name'] ??
            'Owner')
        .toString()
        .split(' ')
        .first;

    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ClayCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 42, color: ClayTheme.warmBrown),
                const SizedBox(height: 10),
                Text(_error!, textAlign: TextAlign.center, style: ClayTheme.body(13.5)),
                const SizedBox(height: 14),
                FilledButton(onPressed: _load, child: const Text('Try Again')),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: ClayTheme.warmBrown,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          // Editorial Atelier Greeting Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [ClayTheme.espresso, Color(0xFF563A2B)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: ClayTheme.clayButtonShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: ClayTheme.peach.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '✦ BLR ATELIER TODAY',
                    style: ClayTheme.body(
                      10,
                      weight: FontWeight.w700,
                      color: ClayTheme.peach,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Hi $userName, ready to sculpt?',
                  style: ClayTheme.display(23, color: ClayTheme.ivory, height: 1.15),
                ),
                const SizedBox(height: 5),
                Text(
                  '${_metrics['pendingOrders'] ?? 0} order(s) waiting to pack • '
                  '${_metrics['pendingCustomRequests'] ?? 0} custom request(s) to quote',
                  style: ClayTheme.body(12.5, color: ClayTheme.peach.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_isDefaultEmail) ...[
            ClayCard(
              color: ClayTheme.warningBg,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.key_rounded, color: ClayTheme.warning, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Using starter login. Replace it with your email in More → My Owner Account.',
                      style: ClayTheme.body(12.5, color: ClayTheme.espresso, height: 1.35),
                    ),
                  ),
                  TextButton(
                    onPressed: () => widget.onNavigateTab(4),
                    child: const Text('Edit'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.28,
            children: [
              _kpiCard(
                'Revenue',
                '₹${_metrics['totalRevenue'] ?? 0}',
                'Paid orders',
                Icons.currency_rupee_rounded,
                ClayTheme.peach,
                ClayTheme.warmBrown,
                onTap: () => widget.onNavigateTab(1),
              ),
              _kpiCard(
                'Pending',
                '${_metrics['pendingOrders'] ?? 0}',
                'Needs packing',
                Icons.local_shipping_outlined,
                ClayTheme.warningBg,
                ClayTheme.warning,
                onTap: () => widget.onNavigateTab(1),
              ),
              _kpiCard(
                'Custom',
                '${_metrics['pendingCustomRequests'] ?? 0}',
                'To review & quote',
                Icons.auto_awesome_rounded,
                ClayTheme.blush.withValues(alpha: 0.35),
                ClayTheme.espresso,
                onTap: () => widget.onNavigateTab(3),
              ),
              _kpiCard(
                'Low Stock',
                '${_metrics['lowStockCount'] ?? 0}',
                '≤ 3 pieces left',
                Icons.warning_amber_rounded,
                ClayTheme.dangerBg,
                ClayTheme.danger,
                onTap: () => widget.onNavigateTab(2),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('Quick Actions', style: ClayTheme.display(19)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _actionChip(Icons.add_box_outlined, 'Add Product',
                    () => widget.onNavigateTab(2)),
                const SizedBox(width: 8),
                _actionChip(Icons.shopping_bag_outlined, 'Ship Orders',
                    () => widget.onNavigateTab(1)),
                const SizedBox(width: 8),
                _actionChip(Icons.request_quote_outlined, 'Quote Custom',
                    () => widget.onNavigateTab(3)),
                const SizedBox(width: 8),
                _actionChip(Icons.local_offer_outlined, 'Coupons & More',
                    () => widget.onNavigateTab(4)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent Orders', style: ClayTheme.display(19)),
              TextButton(
                onPressed: () => widget.onNavigateTab(1),
                child: const Text('View all →'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_recentOrders.isEmpty)
            ClayCard(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No orders yet — they will appear right here.',
                style: ClayTheme.body(13.5, color: ClayTheme.mutedBrown),
              ),
            )
          else
            ..._recentOrders.map((o) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ClayCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    onTap: () => widget.onNavigateTab(1),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: ClayTheme.cream,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.inventory_2_outlined,
                              color: ClayTheme.warmBrown, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '#${o['orderNumber'] ?? ''}',
                                style: ClayTheme.body(13.5, weight: FontWeight.w700),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                o['customerName']?.toString() ?? '',
                                style: ClayTheme.body(12, color: ClayTheme.mutedBrown),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${o['total'] ?? 0}',
                              style: ClayTheme.display(16, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            ClayPill.forOrderStatus(o['orderStatus']?.toString() ?? 'PENDING'),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
          if (_lowStock.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Low Stock Alerts', style: ClayTheme.display(19)),
            const SizedBox(height: 8),
            ..._lowStock.take(4).map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClayCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    onTap: () => widget.onNavigateTab(2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            p['name']?.toString() ?? '',
                            style: ClayTheme.body(13.5, weight: FontWeight.w600),
                          ),
                        ),
                        ClayPill(
                          label: '${p['stock'] ?? 0} left',
                          bg: ClayTheme.dangerBg,
                          fg: ClayTheme.danger,
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _kpiCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color iconBg,
    Color iconFg, {
    VoidCallback? onTap,
  }) {
    return ClayCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: ClayTheme.body(
                  10.5,
                  weight: FontWeight.w700,
                  color: ClayTheme.textMuted,
                  letterSpacing: 0.7,
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: iconFg),
              ),
            ],
          ),
          Text(value, style: ClayTheme.display(26, weight: FontWeight.w700, height: 1.0)),
          Text(subtitle, style: ClayTheme.body(11.5, color: ClayTheme.mutedBrown)),
        ],
      ),
    );
  }

  Widget _actionChip(IconData icon, String label, VoidCallback onTap) {
    return ClayCard(
      radius: 999,
      color: ClayTheme.cream,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: ClayTheme.warmBrown),
          const SizedBox(width: 7),
          Text(label, style: ClayTheme.body(12.5, weight: FontWeight.w700)),
        ],
      ),
    );
  }
}
