import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/clay_widgets.dart';

class CustomOrdersTab extends StatefulWidget {
  const CustomOrdersTab({super.key});

  @override
  State<CustomOrdersTab> createState() => _CustomOrdersTabState();
}

class _CustomOrdersTabState extends State<CustomOrdersTab> {
  bool _loading = true;
  bool _sheetOpen = false;
  String? _error;
  List<dynamic> _requests = [];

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
    final res = await ApiService.instance.getCustomOrders();
    if (!mounted) return;
    if (res.success && res.data is List) {
      setState(() {
        _requests = res.data as List<dynamic>;
        _loading = false;
      });
    } else {
      setState(() {
        _error = res.error ?? 'Failed to load custom orders.';
        _loading = false;
      });
    }
  }

  Future<void> _openQuoteSheet(Map<String, dynamic> req) async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    try {
      await _showQuoteSheet(req);
    } finally {
      _sheetOpen = false;
    }
  }

  Future<void> _showQuoteSheet(Map<String, dynamic> req) async {
    final priceCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '14');
    final notesCtrl = TextEditingController(
      text: 'Hand-sculpted with love at our Bangalore studio.',
    );

    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ClayTheme.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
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
              Text(
                '${req['referenceNumber'] ?? ''}',
                style: ClayTheme.display(20),
              ),
              const SizedBox(height: 2),
              Text(
                '${req['category'] ?? ''} • ${req['name'] ?? ''} • ${req['phone'] ?? ''}',
                style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown),
              ),
              const SizedBox(height: 12),
              ClayCard(
                color: ClayTheme.cream.withValues(alpha: 0.65),
                radius: 14,
                padding: const EdgeInsets.all(13),
                child: Text(
                  req['description']?.toString() ?? '',
                  style: ClayTheme.body(13, height: 1.45),
                ),
              ),
              const SizedBox(height: 16),
              Text('Send Price Quote', style: ClayTheme.display(17)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quote Price (₹) *'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: daysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Days to Make'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Message for Buyer'),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () async {
                    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
                    if (price <= 0) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('Enter a valid price in ₹.')),
                      );
                      return;
                    }
                    final res = await ApiService.instance.sendCustomQuote(
                      req['id'].toString(),
                      price: price,
                      productionDays: int.tryParse(daysCtrl.text.trim()) ?? 14,
                      notes: notesCtrl.text.trim(),
                    );
                    if (!ctx.mounted) return;
                    if (res.success) {
                      Navigator.pop(ctx, true);
                    } else {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(res.error ?? 'Failed to send quote')),
                      );
                    }
                  },
                  child: const Text('Send Quote to Customer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (sent == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quote sent! Status updated to QUOTED.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: ClayTheme.warmBrown));
    }
    if (_error != null) {
      return Center(child: Text(_error!, style: ClayTheme.body(13.5)));
    }
    if (_requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ClayCard(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 36, color: ClayTheme.blush),
                const SizedBox(height: 10),
                Text('No custom requests yet', style: ClayTheme.display(18)),
                const SizedBox(height: 4),
                Text(
                  'Bespoke clay inquiries from shoppers will land here.',
                  textAlign: TextAlign.center,
                  style: ClayTheme.body(13, color: ClayTheme.mutedBrown),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: ClayTheme.warmBrown,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: _requests.length,
        separatorBuilder: (_, _) => const SizedBox(height: 11),
        itemBuilder: (_, idx) {
          final r = _requests[idx] as Map<String, dynamic>;
          final latestQuote = r['latestQuote'] as Map<String, dynamic>?;
          return ClayCard(
            onTap: () => _openQuoteSheet(r),
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${r['referenceNumber'] ?? ''} • ${r['category'] ?? ''}',
                        style: ClayTheme.body(13.5, weight: FontWeight.w800),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ClayPill.forOrderStatus(r['status']?.toString() ?? 'NEW'),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${r['name'] ?? ''} • Qty: ${r['quantity'] ?? 1}',
                  style: ClayTheme.body(12.5, color: ClayTheme.warmBrown, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  r['description']?.toString() ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown, height: 1.4),
                ),
                if (latestQuote != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ClayTheme.peach.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Quoted: ₹${latestQuote['price']} (${latestQuote['productionDays']} days)',
                      style: ClayTheme.body(12, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
