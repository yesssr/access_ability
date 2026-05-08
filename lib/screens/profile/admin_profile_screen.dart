// Tujuan: Menampilkan profil khusus admin yang terpisah dari profil user agar navigasi bottom bar admin tetap konsisten saat membuka menu Profil.
// Caller: GoRouter /admin/profile dan bottom navigation admin.
// Dependensi: authProvider, AppBottomNavigation, AppPage/AppSectionCard/AppMetricTile/AppStatusPill, AppTheme.
// Main Functions: AdminProfileScreen.build, _handleLogout.
// Side Effects: Menampilkan ringkasan akun admin, lalu logout ke /auth/login saat tombol keluar ditekan.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';

class AdminProfileScreen extends ConsumerWidget {
  const AdminProfileScreen({super.key});

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
    if (!context.mounted) {
      return;
    }
    context.go('/auth/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final initials = (user?.fullName ?? 'Admin')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    final profileImage = user?.imageUrl?.isNotEmpty == true
        ? NetworkImage(user!.imageUrl!)
        : null;

    return AppPage(
      appBar: AppBar(title: const Text('Profil Admin')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.admin,
        currentIndex: 2,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          AppHeroPanel(
            badge: 'Akses Admin',
            title: user?.fullName.isNotEmpty == true ? user!.fullName : 'Admin',
            subtitle:
                'Akun ini dipakai untuk memantau dashboard, verifikasi provider, dan mengelola sistem.',
            trailing: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                ),
                image: profileImage != null
                    ? DecorationImage(image: profileImage, fit: BoxFit.cover)
                    : null,
              ),
              child: profileImage == null
                  ? Center(
                      child: Text(
                        initials.isEmpty ? 'A' : initials,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 860;

              final infoCard = AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName.isNotEmpty == true
                                    ? user!.fullName
                                    : 'Admin',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user?.email ?? 'Belum ada email',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const AppStatusPill(
                          label: 'Admin',
                          color: AppTheme.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ProfileMetaChip(
                          icon: Icons.badge_outlined,
                          label: 'Role',
                          value: user?.role ?? 'admin',
                        ),
                        _ProfileMetaChip(
                          icon: Icons.phone_outlined,
                          label: 'Telepon',
                          value: user?.phoneNumber?.isNotEmpty == true
                              ? user!.phoneNumber!
                              : '-',
                        ),
                        _ProfileMetaChip(
                          icon: Icons.fingerprint,
                          label: 'User ID',
                          value: user?.id.isNotEmpty == true ? user!.id : '-',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: authState.loading
                          ? null
                          : () => _handleLogout(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB91C1C),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluar dari akun'),
                    ),
                  ],
                ),
              );

              final statsCard = AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Akses cepat',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Menu admin dibuat terpisah supaya bottom navigation tidak jatuh ke role user.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    const Row(
                      children: [
                        Expanded(
                          child: AppMetricTile(
                            label: 'Dashboard',
                            value: 'Admin',
                            icon: Icons.dashboard_outlined,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: AppMetricTile(
                            label: 'Verifikasi',
                            value: 'Provider',
                            icon: Icons.verified_user_outlined,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              if (stacked) {
                return Column(
                  children: [
                    infoCard,
                    const SizedBox(height: 16),
                    statsCard,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: infoCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: statsCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileMetaChip extends StatelessWidget {
  const _ProfileMetaChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppTheme.brandDeep),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.mutedInk,
                    ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}