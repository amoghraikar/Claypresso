import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';

class DiscountsScreen extends StatefulWidget {
  const DiscountsScreen({super.key});

  @override
  State<DiscountsScreen> createState() => _DiscountsScreenState();
}

class _DiscountsScreenState extends State<DiscountsScreen> {
  bool _loading = true;
  List<DiscountItem> _discounts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.instance.getDiscounts();
    if (!mounted) return;
    final rawList = res.data is List ? res.data as List<dynamic> : const [];
    setState(() {
      _discounts = rawList
          .whereType<Map<String, dynamic>>()
          .map(DiscountItem.fromJson)
          .toList();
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
                final d = _discounts[idx];
                return ClayCard(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.code, style: ClayTheme.display(17, weight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text(
                            '${d.displayLabel} • Min ₹${d.minimumOrderValue.toStringAsFixed(0)} • Used: ${d.usedCount}',
                            style: ClayTheme.body(12.5, color: ClayTheme.mutedBrown),
                          ),
                        ],
                      ),
                      ClayPill.forOrderStatus(d.active ? 'ACTIVE' : 'OFF'),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
