// Tujuan: Bottom navigation mobile-native dengan hierarchy visual yang konsisten untuk role user, provider, dan admin.
// Caller: Dashboard/search/booking/profile screens.
// Dependensi: GoRouter, Material NavigationBar, AppTheme.
// Main Functions: AppBottomNavigation.
// Side Effects: Navigasi route saat item bottom bar dipilih.
// Update: Ditambahkan menu khusus untuk `admin` (Dashboard, Kelola Users, Profil).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';

enum AppNavRole { user, provider, admin }

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.role,
    required this.currentIndex,
  });

  final AppNavRole role;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final items = switch (role) {
      AppNavRole.user => const [
        _NavItem(
          icon: Icons.home_outlined,
          selectedIcon: Icons.home,
          label: 'Beranda',
          route: '/dashboard/user',
        ),
        _NavItem(
          icon: Icons.search_outlined,
          selectedIcon: Icons.search,
          label: 'Cari',
          route: '/providers',
        ),
        _NavItem(
          icon: Icons.event_note_outlined,
          selectedIcon: Icons.event_note,
          label: 'Booking',
          route: '/bookings',
        ),
        _NavItem(
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          label: 'Profil',
          route: '/profile',
        ),
      ],
      AppNavRole.provider => const [
        _NavItem(
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
          label: 'Dashboard',
          route: '/dashboard/provider?tab=0',
        ),
        _NavItem(
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
          label: 'Booking',
          route: '/dashboard/provider?tab=1',
        ),
        _NavItem(
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          label: 'Profil',
          route: '/provider/profile',
        ),
      ],
      AppNavRole.admin => const [
        _NavItem(
          icon: Icons.verified_user_outlined,
          selectedIcon: Icons.verified_user,
          label: 'Dashboard',
          route: '/dashboard/admin',
        ),
        _NavItem(
          icon: Icons.people_outline,
          selectedIcon: Icons.people,
          label: 'Kelola Users',
          route: '/dashboard/admin?tab=1',
        ),
        _NavItem(
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          label: 'Profil',
          route: '/admin/profile',
        ),
      ],
    };

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex.clamp(0, items.length - 1),
        onDestinationSelected: (index) => context.go(items[index].route),
        destinations: [
          for (final item in items)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String route;
}
