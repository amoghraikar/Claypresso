import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  bool _loading = true;
  List<ReviewItem> _reviews = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.instance.getReviews();
    if (!mounted) return;
    final rawList = res.data is List ? res.data as List<dynamic> : const [];
    setState(() {
      _reviews = rawList
          .whereType<Map<String, dynamic>>()
          .map(ReviewItem.fromJson)
          .toList();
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
                final r = _reviews[idx];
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
                              '${r.authorName} • ${r.rating}★',
                              style: ClayTheme.body(13.5, weight: FontWeight.w700),
                            ),
                          ),
                          ClayPill.forOrderStatus(r.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(r.productName, style: ClayTheme.body(12, color: ClayTheme.textMuted)),
                      const SizedBox(height: 6),
                      Text(r.content, style: ClayTheme.body(13, height: 1.4)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _setStatus(r.id, 'REJECTED'),
                            child: const Text('Reject', style: TextStyle(color: ClayTheme.danger)),
                          ),
                          const SizedBox(width: 6),
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: ClayTheme.success),
                            onPressed: () => _setStatus(r.id, 'APPROVED'),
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
