import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';
import 'more/customers_screen.dart';
import 'more/discounts_screen.dart';
import 'more/owner_account_screen.dart';
import 'more/reviews_screen.dart';
import 'more/settings_screen.dart';
import 'more/team_screen.dart';

class MoreTab extends StatelessWidget {
  final VoidCallback onSignOut;
  const MoreTab({super.key, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final rawUser = ApiService.instance.currentUser;
    final user = rawUser != null ? OwnerUser.fromJson(rawUser) : null;
    final displayName = user?.name ?? 'Studio Owner';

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
                      user?.email ?? '',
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
                  'View and create promo codes', () => _open(context, const DiscountsScreen())),
              const Divider(),
              _tile(context, Icons.rate_review_outlined, 'Customer Reviews',
                  'Approve or reject reviews', () => _open(context, const ReviewsScreen())),
              const Divider(),
              _tile(context, Icons.people_outline_rounded, 'Customers',
                  'View buyers and spending', () => _open(context, const CustomersScreen())),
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
                  'Shipping rates, status & banner', () => _open(context, const StoreSettingsScreen())),
              const Divider(),
              _tile(context, Icons.key_outlined, 'My Owner Account',
                  'Change email, name & password', () => _open(context, const OwnerAccountScreen())),
              const Divider(),
              _tile(context, Icons.group_add_outlined, 'Studio Team',
                  'Add or remove co-owners', () => _open(context, const TeamScreen())),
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
          child: Image.asset('assets/logo.png',
              height: 24, opacity: const AlwaysStoppedAnimation(0.55)),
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
