import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../theme.dart';
import '../../widgets/clay_widgets.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  bool _loading = true;
  List<OwnerUser> _team = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.instance.getTeam();
    if (!mounted) return;
    final rawList = res.data is List ? res.data as List<dynamic> : const [];
    setState(() {
      _team = rawList
          .whereType<Map<String, dynamic>>()
          .map(OwnerUser.fromJson)
          .toList();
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
    final currentId = ApiService.instance.currentUser?['id']?.toString();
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
                final m = _team[idx];
                final isYou = m.id == currentId;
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
                          (m.name.isNotEmpty ? m.name[0] : 'A').toUpperCase(),
                          style: ClayTheme.display(16, weight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m.name}${isYou ? ' (You)' : ''}',
                              style: ClayTheme.body(14, weight: FontWeight.w700),
                            ),
                            Text(m.email, style: ClayTheme.body(12, color: ClayTheme.textMuted)),
                          ],
                        ),
                      ),
                      if (!isYou)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: ClayTheme.danger),
                          onPressed: () async {
                            final res = await ApiService.instance.removeTeamMember(m.id);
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
