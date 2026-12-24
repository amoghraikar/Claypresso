import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  bool _loading = true;
  List<CustomerItem> _customers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.instance.getCustomers();
    if (!mounted) return;
    final data = res.data;
    final rawList = data is Map && data['customers'] is List
        ? data['customers'] as List<dynamic>
        : const [];
    setState(() {
      _customers = rawList
          .whereType<Map<String, dynamic>>()
          .map(CustomerItem.fromJson)
          .toList();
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
                    final c = _customers[idx];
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
                              (c.name.isNotEmpty ? c.name[0] : 'C').toUpperCase(),
                              style: ClayTheme.display(17, weight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name, style: ClayTheme.body(14, weight: FontWeight.w700)),
                                Text('${c.email}\n${c.phone}',
                                    style: ClayTheme.body(12, color: ClayTheme.textMuted)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('₹${c.totalSpend.toStringAsFixed(0)}',
                                  style: ClayTheme.display(16, weight: FontWeight.w700)),
                              Text('${c.orderCount} orders',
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
