import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/clay_widgets.dart';

class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key});

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  static const List<String> _filters = [
    'ALL',
    'PENDING',
    'PROCESSING',
    'IN_PRODUCTION',
    'SHIPPED',
    'DELIVERED',
    'CANCELLED',
  ];

  static const Map<String, List<String>> _validTransitions = {
    'PENDING': ['PAID', 'PROCESSING', 'CANCELLED'],
    'PAID': ['PROCESSING', 'IN_PRODUCTION', 'CANCELLED'],
    'PROCESSING': ['IN_PRODUCTION', 'SHIPPED', 'CANCELLED'],
    'IN_PRODUCTION': ['SHIPPED', 'CANCELLED'],
    'SHIPPED': ['DELIVERED', 'CANCELLED'],
    'DELIVERED': ['COMPLETED', 'REFUNDED'],
    'COMPLETED': ['REFUNDED'],
    'CANCELLED': [],
    'REFUNDED': [],
  };

  String _selectedStatus = 'ALL';
  bool _loading = true;
  bool _sheetOpen = false;
  String? _error;
  List<dynamic> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ApiService.instance.getOrders(status: _selectedStatus);
    if (!mounted) return;
    if (res.success && res.data is List) {
      setState(() {
        _orders = res.data as List<dynamic>;
        _loading = false;
      });
    } else {
      setState(() {
        _error = res.error ?? 'Failed to load orders.';
        _loading = false;
      });
    }
  }

  Future<void> _openOrderSheet(Map<String, dynamic> orderSummary) async {
    // Prevent double-taps from stacking two identical sheets
    if (_sheetOpen) return;
    _sheetOpen = true;
    try {
      await _showOrderSheet(orderSummary);
    } finally {
      _sheetOpen = false;
    }
  }

  Future<void> _showOrderSheet(Map<String, dynamic> orderSummary) async {
    // Open sheet IMMEDIATELY (0ms!) with summary data and enrich in background
    Map<String, dynamic> order = Map<String, dynamic>.from(orderSummary);
    bool loadingDetails = true;
    bool detailsStarted = false;

    final currentStatus = order['orderStatus']?.toString() ?? 'PENDING';
    final nextOptions = [currentStatus, ...(_validTransitions[currentStatus] ?? [])];
    String chosenStatus = currentStatus;
    String chosenCourier = order['courier']?.toString() ?? 'India Post';
    final trackingCtrl = TextEditingController(text: order['trackingNumber']?.toString() ?? '');
    Map address = order['shippingAddress'] is Map
        ? order['shippingAddress'] as Map
        : <String, dynamic>{};
    List items = order['items'] is List ? order['items'] as List : [];
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ClayTheme.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          if (!detailsStarted) {
            detailsStarted = true;
            ApiService.instance
                .getOrderDetail(orderSummary['id'].toString())
                .then((detailRes) {
              if (!ctx.mounted) return;
              setSheetState(() {
                loadingDetails = false;
                if (detailRes.success && detailRes.data is Map<String, dynamic>) {
                  order = detailRes.data as Map<String, dynamic>;
                  if (order['shippingAddress'] is Map) {
                    address = order['shippingAddress'] as Map;
                  }
                  if (order['items'] is List) {
                    items = order['items'] as List;
                  }
                  if (order['trackingNumber'] != null && trackingCtrl.text.isEmpty) {
                    trackingCtrl.text = order['trackingNumber'].toString();
                  }
                }
              });
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 14,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: ClayTheme.lightTaupe,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '#${order['orderNumber'] ?? ''}',
                          style: ClayTheme.display(20),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (loadingDetails) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ClayTheme.warmBrown,
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      ClayPill.forOrderStatus(currentStatus),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${order['customerName'] ?? ''} • ${order['customerPhone'] ?? ''}\n'
                    '${order['customerEmail'] ?? ''}',
                    style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown, height: 1.45),
                  ),
                  if (address.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ClayCard(
                      color: ClayTheme.cream.withValues(alpha: 0.6),
                      padding: const EdgeInsets.all(13),
                      radius: 14,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 18, color: ClayTheme.warmBrown),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${address['addressLine1'] ?? ''}\n'
                              '${address['city'] ?? ''}, ${address['state'] ?? ''} - ${address['pincode'] ?? ''}',
                              style: ClayTheme.body(12.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text('Items', style: ClayTheme.display(16)),
                  const SizedBox(height: 8),
                  ...items.map((it) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            ProductThumb(
                              imagePath: it['imageSnapshot']?.toString(),
                              size: 46,
                              radius: 10,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    it['productNameSnapshot']?.toString() ?? '',
                                    style: ClayTheme.body(13, weight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Qty: ${it['quantity']}',
                                    style: ClayTheme.body(11.5, color: ClayTheme.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₹${it['subtotal'] ?? 0}',
                              style: ClayTheme.body(13.5, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      )),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total (${order['paymentStatus'] ?? ''})',
                          style: ClayTheme.body(13, color: ClayTheme.mutedBrown, weight: FontWeight.w600)),
                      Text(
                        '₹${order['total'] ?? 0}',
                        style: ClayTheme.display(20, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  if ((order['paymentStatus']?.toString().toUpperCase() ?? '') != 'PAID' &&
                      currentStatus != 'CANCELLED') ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: ClayTheme.success,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() => saving = true);
                                final res = await ApiService.instance.updateOrder(
                                  order['id'].toString(),
                                  paymentStatus: 'PAID',
                                  orderStatus: currentStatus == 'PENDING'
                                      ? 'PROCESSING'
                                      : currentStatus,
                                );
                                if (!ctx.mounted) return;
                                if (res.success) {
                                  Navigator.pop(ctx, true);
                                } else {
                                  setSheetState(() => saving = false);
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            res.error ?? 'Could not mark order as paid.')),
                                  );
                                }
                              },
                        icon: const Icon(Icons.verified_rounded, size: 18),
                        label: Text(
                          saving ? 'Confirming...' : 'Confirm Payment Received (Mark Paid)',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: chosenStatus,
                    decoration: const InputDecoration(labelText: 'Order Status'),
                    items: nextOptions
                        .toSet()
                        .map((s) => DropdownMenuItem<String>(
                            value: s, child: Text(s.replaceAll('_', ' '))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => chosenStatus = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: const ['India Post', 'DTDC', 'Blue Dart', 'Delhivery']
                            .contains(chosenCourier)
                        ? chosenCourier
                        : 'India Post',
                    decoration: const InputDecoration(labelText: 'Courier Partner'),
                    items: const ['India Post', 'DTDC', 'Blue Dart', 'Delhivery']
                        .map((c) => DropdownMenuItem<String>(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => chosenCourier = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: trackingCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tracking Number (optional)',
                      hintText: 'e.g. DTDC123456789',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              final res = await ApiService.instance.updateOrder(
                                order['id'].toString(),
                                orderStatus: chosenStatus,
                                courier: chosenCourier,
                                trackingNumber: trackingCtrl.text.trim(),
                              );
                              if (!ctx.mounted) return;
                              if (res.success) {
                                Navigator.pop(ctx, true);
                              } else {
                                setSheetState(() => saving = false);
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(res.error ?? 'Failed to update order')),
                                );
                              }
                            },
                      child: const Text('Save Order Update'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) {
      await _loadOrders();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order updated successfully!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final f = _filters[idx];
              final selected = f == _selectedStatus;
              return ChoiceChip(
                label: Text(f.replaceAll('_', ' ')),
                selected: selected,
                selectedColor: ClayTheme.peach,
                backgroundColor: ClayTheme.cream,
                onSelected: (_) {
                  setState(() => _selectedStatus = f);
                  _loadOrders();
                },
              );
            },
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown))
              : _error != null
                  ? Center(child: Text(_error!, style: ClayTheme.body(13.5)))
                  : _orders.isEmpty
                      ? Center(
                          child: Text(
                            'No orders in this status.',
                            style: ClayTheme.body(13.5, color: ClayTheme.textMuted),
                          ),
                        )
                      : RefreshIndicator(
                          color: ClayTheme.warmBrown,
                          onRefresh: _loadOrders,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                            itemCount: _orders.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 11),
                            itemBuilder: (_, idx) {
                              final o = _orders[idx] as Map<String, dynamic>;
                              final status = o['orderStatus']?.toString() ?? 'PENDING';
                              final items = o['items'] is List ? o['items'] as List : [];
                              final firstImg = items.isNotEmpty
                                  ? (items.first as Map)['imageSnapshot']?.toString()
                                  : null;
                              return ClayCard(
                                onTap: () => _openOrderSheet(o),
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    ProductThumb(imagePath: firstImg, size: 54, radius: 14),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  '#${o['orderNumber'] ?? ''}',
                                                  style: ClayTheme.body(13.5,
                                                      weight: FontWeight.w800),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              ClayPill.forOrderStatus(status),
                                            ],
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            '${o['customerName'] ?? ''} • ${items.length} item(s)',
                                            style: ClayTheme.body(12.5,
                                                color: ClayTheme.mutedBrown),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '₹${o['total'] ?? 0}',
                                                style: ClayTheme.display(17,
                                                    weight: FontWeight.w700),
                                              ),
                                              Text(
                                                o['paymentStatus']?.toString() ?? '',
                                                style: ClayTheme.body(
                                                  11,
                                                  weight: FontWeight.w700,
                                                  color: o['paymentStatus'] == 'PAID'
                                                      ? ClayTheme.success
                                                      : ClayTheme.warning,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}
