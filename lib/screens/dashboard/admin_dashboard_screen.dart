// Tujuan: Menampilkan dashboard admin dengan tab verifikasi provider dan tab kelola users (placeholder pengembangan), termasuk kartu pengajuan yang dapat ditekan untuk membuka detail.
// Caller: GoRouter /dashboard/admin.
// Dependensi: AuthProvider, ProviderRepository, AppBottomNavigation, model ProviderProfile, AppPage/AppSectionCard/AppMessageState, AppTheme.
// Main Functions: AdminDashboardScreen.build, _loadProviders, _verify, _ActionCard.build, _VerificationCard.build.
// Side Effects: GET /api/v1/providers dan PATCH /api/v1/providers/:id/verification, dengan tab query `?tab=1` untuk area kelola users yang masih bertahap.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/provider.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  Future<List<ProviderProfile>> _loadProviders(WidgetRef ref) async {
    final paginated = await ref
        .read(providerRepositoryProvider)
        .getProviders(query: {'verifiedOnly': false, 'limit': 50, 'page': 1});
    return paginated.items
        .where(
          (item) {
            final status = item.verificationStatus.toLowerCase();
            final alreadyVerified =
                status == 'approved' || status == 'verified' || item.isVerified;
            return !alreadyVerified;
          },
        )
        .toList();
  }

  Future<void> _verify(
    BuildContext context,
    WidgetRef ref,
    ProviderProfile provider,
    String status,
  ) async {
    try {
      await ref
          .read(providerRepositoryProvider)
          .verifyProvider(provider.id, status);
      ref.invalidate(providerRepositoryProvider);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status provider diperbarui')),
      );
    } catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal verifikasi: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab =
      int.tryParse(GoRouterState.of(context).uri.queryParameters['tab'] ?? '0') ??
      0;
    final activeTab = tab == 1 ? 1 : 0;
    final onUserManagementTab = activeTab == 1;

    final auth = ref.watch(authProvider);
    final adminName = auth.user?.fullName.isNotEmpty == true
        ? auth.user!.fullName
        : 'Admin';
    final verificationFuture = onUserManagementTab
      ? Future.value(const <ProviderProfile>[])
      : _loadProviders(ref);

    return AppPage(
      appBar: AppBar(title: const Text('Admin Dashboard')),
      bottomNavigationBar: AppBottomNavigation(
        role: AppNavRole.admin,
        currentIndex: activeTab,
      ),
      child: FutureBuilder<List<ProviderProfile>>(
        future: verificationFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const CenterLoading();
          }

          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                AppMessageState(
                  title: 'Gagal memuat provider',
                  message: snapshot.error.toString(),
                ),
              ],
            );
          }

          final providers = snapshot.data ?? const <ProviderProfile>[];

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ringkasan Pengajuan',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Selamat datang, $adminName. Pilih pengajuan provider untuk melihat detail verifikasi, sertifikat, dan data lokasi lengkap.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.verified_user_rounded,
                      tone: AppTheme.info,
                      title: 'Verifikasi Provider',
                      subtitle:
                          'Review dan verifikasi pengajuan provider yang menunggu.',
                      badge: '${providers.length} menunggu',
                      active: !onUserManagementTab,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.people_alt_outlined,
                      tone: AppTheme.mutedInk,
                      title: 'Kelola Users',
                      subtitle:
                          'Modul manajemen akun akan tersedia setelah API final siap.',
                      badge: onUserManagementTab ? 'Tahap pengembangan' : 'Preview',
                      active: onUserManagementTab,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (onUserManagementTab)
                const AppSectionCard(
                  child: AppMessageState(
                    title: 'Kelola Users masih tahap pengembangan',
                    message:
                        'Tim sedang menyiapkan modul manajemen pengguna untuk admin. Versi berikutnya akan mencakup daftar akun, filter role, dan aksi moderasi.',
                    icon: Icons.construction_rounded,
                  ),
                )
              else
                AppSectionCard(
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
                                  'Verifikasi Provider',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Review dan verifikasi pengajuan provider yang masih menunggu.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: providers.isEmpty
                                  ? AppTheme.surface
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              providers.isEmpty
                                  ? 'Tidak ada antrean'
                                  : '${providers.length} menunggu',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: providers.isEmpty
                                        ? AppTheme.mutedInk
                                        : AppTheme.info,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (providers.isEmpty)
                        const AppMessageState(
                          title: 'Tidak ada provider menunggu verifikasi',
                          message:
                              'Saat ada pendaftaran provider baru, daftar review akan muncul di sini.',
                          icon: Icons.verified_user_outlined,
                        )
                      else
                        for (final provider in providers) ...[
                          _VerificationCard(
                            provider: provider,
                            onTapDetail: () => context.push(
                              '/dashboard/admin/providers/${provider.id}',
                              extra: provider,
                            ),
                            onApprove: () =>
                                _verify(context, ref, provider, 'approved'),
                            onReject: () =>
                                _verify(context, ref, provider, 'rejected'),
                          ),
                          if (provider != providers.last)
                            const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.active,
  });

  final IconData icon;
  final Color tone;
  final String title;
  final String subtitle;
  final String badge;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: active ? 0.12 : 0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: tone, size: 30),
          ),
          const SizedBox(height: 18),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFEFF6FF) : AppTheme.surface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: active ? AppTheme.info : AppTheme.mutedInk,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationCard extends StatelessWidget {
  const _VerificationCard({
    required this.provider,
    required this.onTapDetail,
    required this.onApprove,
    required this.onReject,
  });

  final ProviderProfile provider;
  final VoidCallback onTapDetail;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  String _locationLabel() {
    final parts = <String>[
      if ((provider.regencyName ?? '').trim().isNotEmpty)
        provider.regencyName!.trim(),
      if ((provider.provinceName ?? '').trim().isNotEmpty)
        provider.provinceName!.trim(),
    ];
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    if (provider.baseLocationCity.trim().isNotEmpty) {
      return provider.baseLocationCity;
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final initials = provider.fullName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top area is clickable to view detail. Buttons below are interactive
          // and should not be covered by the gesture area.
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTapDetail,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: provider.profileImageUrl != null &&
                                  provider.profileImageUrl!.isNotEmpty
                              ? Image.network(
                                  provider.profileImageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (ctx, err, stack) => _InitialsFallback(
                                    initials: initials.isEmpty ? 'PR' : initials,
                                  ),
                                )
                              : _InitialsFallback(
                                  initials: initials.isEmpty ? 'PR' : initials,
                                ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              provider.fullName,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${provider.email ?? '-'} • ${_locationLabel()}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${AppFormatters.toIdr(provider.pricePerHour)}/jam • ${provider.yearsExperience ?? 0} tahun pengalaman',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (provider.specializations.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.specializations
                          .map((item) => Chip(label: Text(item.name)))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Tekan kartu untuk melihat detail',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.mutedInk,
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB91C1C),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                  ),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.verified_rounded),
                  label: const Text('Verifikasi'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppTheme.brandDeep,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
