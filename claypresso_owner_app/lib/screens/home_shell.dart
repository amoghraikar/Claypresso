import 'package:flutter/material.dart';
import '../theme.dart';
import 'dashboard_tab.dart';
import 'orders_tab.dart';
import 'products_tab.dart';
import 'custom_orders_tab.dart';
import 'more_tab.dart';

class HomeShell extends StatefulWidget {
  final VoidCallback onSignOut;
  const HomeShell({super.key, required this.onSignOut});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  late final List<Widget> _pages;

  static const _titles = [
    '',
    'Orders',
    'Products & Stock',
    'Custom Orders',
    'Studio Menu',
  ];

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardTab(onNavigateTab: _goToTab),
      const OrdersTab(),
      const ProductsTab(),
      const CustomOrdersTab(),
      MoreTab(onSignOut: widget.onSignOut),
    ];
  }

  void _goToTab(int idx) {
    if (idx == _currentIndex) return;
    setState(() => _currentIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClayTheme.ivory,
      appBar: AppBar(
        toolbarHeight: 62,
        title: _currentIndex == 0
            ? Row(
                children: [
                  Image.asset(
                    'assets/logo.png',
                    height: 30,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: ClayTheme.peach,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ClayTheme.blush.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      'SELLER',
                      style: ClayTheme.body(
                        9.5,
                        weight: FontWeight.w800,
                        color: ClayTheme.espresso,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              )
            : Text(_titles[_currentIndex]),
      ),
      // Keep every tab alive in memory so tab switches are 0ms instant
      // with zero re-fetching spinners.
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: ClayTheme.border)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _goToTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              selectedIcon: Icon(Icons.shopping_bag_rounded),
              label: 'Orders',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2_rounded),
              label: 'Catalog',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: 'Custom',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_rounded),
              selectedIcon: Icon(Icons.menu_open_rounded),
              label: 'More',
            ),
          ],
        ),
      ),
    );
  }
}
