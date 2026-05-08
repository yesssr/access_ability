// Tujuan: Menampilkan dashboard admin yang mengikuti isi website, yaitu entry hub verifikasi provider dan daftar provider yang menunggu review dengan hierarki warna dan posisi aksi yang konsisten.
// Caller: GoRouter /dashboard/admin.
// Dependensi: AuthProvider, ProviderRepository, AppBottomNavigation, model ProviderProfile, AppPage/AppSectionCard/AppMessageState, AppTheme.
// Main Functions: AdminDashboardScreen.build, _loadProviders, _verify, _ActionCard.build, _VerificationCard.build.
// Side Effects: GET /api/v1/providers dan PATCH /api/v1/providers/:id/verification, dengan tombol tolak di kiri dan verifikasi di kanan agar pola baca aksi lebih jelas.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
          (item) => item.verificationStatus != 'approved' && !item.isVerified,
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
    final auth = ref.watch(authProvider);
    final adminName = auth.user?.fullName.isNotEmpty == true
        ? auth.user!.fullName
        : 'Admin';
    final verificationFuture = _loadProviders(ref);

    return AppPage(
      appBar: AppBar(title: const Text('Admin Dashboard')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.admin,
        currentIndex: 0,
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
                      'Admin Dashboard',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Selamat datang, $adminName. Kelola verifikasi provider dan sistem dari sini.',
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
                      active: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: _ActionCard(
                      icon: Icons.people_alt_outlined,
                      tone: AppTheme.mutedInk,
                      title: 'Manajemen Pengguna',
                      subtitle:
                          'Area pengelolaan pengguna akan hadir berikutnya.',
                      badge: 'Segera hadir',
                      active: false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
    required this.onApprove,
    required this.onReject,
  });

  final ProviderProfile provider;
  final VoidCallback onApprove;
  final VoidCallback onReject;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Center(
                  child: Text(
                    initials.isEmpty ? 'PR' : initials,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.brandDeep,
                      fontWeight: FontWeight.w900,
                    ),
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
                      '${provider.email ?? '-'} • ${provider.baseLocationCity}',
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
          const SizedBox(height: 16),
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
