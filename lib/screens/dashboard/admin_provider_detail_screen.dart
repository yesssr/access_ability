// Tujuan: Menampilkan detail pengajuan provider khusus admin dengan ringkasan profil, lokasi lengkap, preview foto profil, dan kartu sertifikasi untuk review sebelum keputusan verifikasi.
// Caller: GoRouter /dashboard/admin/providers/:id dan kartu pengajuan di AdminDashboardScreen.
// Dependensi: providerDetailProvider, providerRepositoryProvider, AppBottomNavigation, AppPage/AppSectionCard/AppStatusPill/AppMessageState, AppTheme, AppFormatters.
// Main Functions: AdminProviderDetailScreen.build, _verifyProvider, _verifyCertificate, _mergeWithSeed, _certStatusLabel, _certStatusColor.
// Side Effects: GET detail provider (dengan fallback data list), PATCH verifikasi provider, PATCH verifikasi sertifikat, lalu refresh provider state terkait.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/certificate.dart';
import '../../models/provider.dart';
import '../../providers/app_providers.dart';
import '../../providers/provider_list_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';

class AdminProviderDetailScreen extends ConsumerWidget {
  const AdminProviderDetailScreen({
    super.key,
    required this.providerId,
    this.seedProvider,
  });

  final String providerId;
  final ProviderProfile? seedProvider;

  Future<void> _verifyProvider(
    BuildContext context,
    WidgetRef ref,
    ProviderProfile provider,
    String verificationStatus,
  ) async {
    try {
      await ref
          .read(providerRepositoryProvider)
          .verifyProvider(provider.id, verificationStatus);
      ref.invalidate(providerDetailProvider(provider.id));
      ref.invalidate(providerRepositoryProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            verificationStatus == 'approved'
                ? 'Provider berhasil diverifikasi'
                : 'Provider ditolak',
          ),
        ),
      );
      if (verificationStatus == 'approved') {
        context.pop();
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses verifikasi: $e')),
      );
    }
  }

  String _fullLocation(ProviderProfile provider) {
    final parts = <String>[];
    if ((provider.regencyName ?? '').trim().isNotEmpty) {
      parts.add(provider.regencyName!.trim());
    }
    if ((provider.provinceName ?? '').trim().isNotEmpty) {
      parts.add(provider.provinceName!.trim());
    }
    if (parts.isEmpty && provider.baseLocationCity.trim().isNotEmpty) {
      parts.add(provider.baseLocationCity.trim());
    }
    return parts.isEmpty ? '-' : parts.join(', ');
  }

  String _certStatusLabel(String status) {
    return switch (status.toLowerCase()) {
      'verified' || 'approved' => 'Terverifikasi',
      'rejected' => 'Ditolak',
      _ => 'Menunggu',
    };
  }

  Color _certStatusColor(String status) {
    return switch (status.toLowerCase()) {
      'verified' || 'approved' => AppTheme.brand,
      'rejected' => const Color(0xFFDC2626),
      _ => AppTheme.accent,
    };
  }

  bool _isImageUrl(String url) {
    final normalized = url.toLowerCase();
    return normalized.endsWith('.png') ||
        normalized.endsWith('.jpg') ||
        normalized.endsWith('.jpeg') ||
        normalized.endsWith('.webp');
  }

  String _availabilityDayLabel(int dayOfWeek) {
    const labels = {
      0: 'Minggu',
      1: 'Senin',
      2: 'Selasa',
      3: 'Rabu',
      4: 'Kamis',
      5: 'Jumat',
      6: 'Sabtu',
    };
    return labels[dayOfWeek] ?? 'Hari $dayOfWeek';
  }

  ProviderProfile _mergeWithSeed(ProviderProfile detail) {
    final seed = seedProvider;
    if (seed == null) {
      return detail;
    }

    return ProviderProfile(
      id: detail.id,
      fullName: detail.fullName.isNotEmpty ? detail.fullName : seed.fullName,
      baseLocationCity: detail.baseLocationCity.isNotEmpty
          ? detail.baseLocationCity
          : seed.baseLocationCity,
      pricePerHour: detail.pricePerHour > 0 ? detail.pricePerHour : seed.pricePerHour,
      isVerified: detail.isVerified || seed.isVerified,
      bio: (detail.bio ?? '').trim().isNotEmpty ? detail.bio : seed.bio,
      yearsExperience: detail.yearsExperience ?? seed.yearsExperience,
      profileImageUrl: (detail.profileImageUrl ?? '').trim().isNotEmpty
          ? detail.profileImageUrl
          : seed.profileImageUrl,
      avgRating: detail.avgRating ?? seed.avgRating,
      totalReviews: detail.totalReviews ?? seed.totalReviews,
      verificationStatus: detail.verificationStatus.isNotEmpty
          ? detail.verificationStatus
          : seed.verificationStatus,
      email: (detail.email ?? '').trim().isNotEmpty ? detail.email : seed.email,
      phoneNumber: (detail.phoneNumber ?? '').trim().isNotEmpty
          ? detail.phoneNumber
          : seed.phoneNumber,
      provinceId: detail.provinceId ?? seed.provinceId,
      provinceName: (detail.provinceName ?? '').trim().isNotEmpty
          ? detail.provinceName
          : seed.provinceName,
      regencyId: detail.regencyId ?? seed.regencyId,
      regencyName: (detail.regencyName ?? '').trim().isNotEmpty
          ? detail.regencyName
          : seed.regencyName,
      specializations: detail.specializations.isNotEmpty
          ? detail.specializations
          : seed.specializations,
      certifications: detail.certifications.isNotEmpty
          ? detail.certifications
          : seed.certifications,
      availabilities: detail.availabilities.isNotEmpty
          ? detail.availabilities
          : seed.availabilities,
    );
  }

  Future<void> _verifyCertificate(
    BuildContext context,
    WidgetRef ref,
    ProviderProfile provider,
    ProviderCertificate certificate,
    String verificationStatus,
  ) async {
    try {
      await ref
          .read(providerRepositoryProvider)
          .verifyProviderCertificate(
            provider.id,
            certificate.id,
            verificationStatus,
          );
      ref.invalidate(adminProviderDetailProvider(provider.id));
      ref.invalidate(providerDetailProvider(provider.id));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            verificationStatus == 'approved'
                ? 'Sertifikat berhasil diverifikasi'
                : 'Sertifikat ditolak',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Verifikasi sertifikat gagal. Pastikan endpoint backend tersedia. Detail: $e',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(adminProviderDetailProvider(providerId));

    return AppPage(
      appBar: AppBar(title: const Text('Detail Pengajuan Provider')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.admin,
        currentIndex: 0,
      ),
      child: detailAsync.when(
        data: (rawProvider) {
          final provider = _mergeWithSeed(rawProvider);
          final certifications = provider.certifications;
          final activeAvailabilities = provider.availabilities
              .where((item) => item.isActive)
              .toList();
          final initials = provider.fullName
              .split(RegExp(r'\s+'))
              .where((part) => part.isNotEmpty)
              .take(2)
              .map((part) => part[0])
              .join()
              .toUpperCase();

          final providerStatus = provider.verificationStatus.toLowerCase();
          final statusColor = switch (providerStatus) {
            'verified' || 'approved' => AppTheme.brand,
            'rejected' => const Color(0xFFDC2626),
            _ => AppTheme.accent,
          };
          final statusLabel = switch (providerStatus) {
            'verified' || 'approved' => 'Terverifikasi',
            'rejected' => 'Ditolak',
            _ => 'Menunggu',
          };

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              AppSectionCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: provider.profileImageUrl != null &&
                                    provider.profileImageUrl!.isNotEmpty
                                ? Image.network(
                                    provider.profileImageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Center(
                                      child: Text(
                                        initials.isEmpty ? 'PR' : initials,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w900,
                                              color: AppTheme.brandDeep,
                                            ),
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      initials.isEmpty ? 'PR' : initials,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.brandDeep,
                                          ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      provider.fullName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                  ),
                                  AppStatusPill(
                                    label: statusLabel,
                                    color: statusColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                provider.email ?? '-',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _fullLocation(provider),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppTheme.mutedInk),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  AppStatusPill(
                                    label: AppFormatters.toIdr(
                                      provider.pricePerHour,
                                    ),
                                    color: AppTheme.info,
                                  ),
                                  AppStatusPill(
                                    label: provider.yearsExperience != null
                                        ? '${provider.yearsExperience} tahun pengalaman'
                                        : 'Pengalaman belum diisi',
                                    color: AppTheme.accent,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      provider.bio?.trim().isNotEmpty == true
                          ? provider.bio!
                          : 'Belum ada deskripsi pengajuan provider.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _verifyProvider(
                              context,
                              ref,
                              provider,
                              'rejected',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFB91C1C),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                            ),
                            icon: const Icon(Icons.close_rounded),
                            label: const Text('Tolak Pengajuan'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _verifyProvider(
                              context,
                              ref,
                              provider,
                              'approved',
                            ),
                            icon: const Icon(Icons.verified_rounded),
                            label: const Text('Verifikasi Provider'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'Informasi Dasar',
                      subtitle:
                          'Data inti provider untuk validasi identitas dan kelengkapan pengajuan.',
                    ),
                    const SizedBox(height: 14),
                    _DetailLine(
                      icon: Icons.mail_outline,
                      label: 'Email',
                      value: (provider.email ?? '').trim().isNotEmpty
                          ? provider.email!
                          : '-',
                    ),
                    const SizedBox(height: 10),
                    _DetailLine(
                      icon: Icons.phone_outlined,
                      label: 'Telepon',
                      value: (provider.phoneNumber ?? '').trim().isNotEmpty
                          ? provider.phoneNumber!
                          : '-',
                    ),
                    const SizedBox(height: 10),
                    _DetailLine(
                      icon: Icons.location_city_outlined,
                      label: 'Kota Basis',
                      value: provider.baseLocationCity.trim().isNotEmpty
                          ? provider.baseLocationCity
                          : '-',
                    ),
                    const SizedBox(height: 10),
                    _DetailLine(
                      icon: Icons.map_outlined,
                      label: 'Kabupaten/Provinsi',
                      value: _fullLocation(provider),
                    ),
                    const SizedBox(height: 10),
                    _DetailLine(
                      icon: Icons.payments_outlined,
                      label: 'Tarif',
                      value: provider.pricePerHour > 0
                          ? '${AppFormatters.toIdr(provider.pricePerHour)} / jam'
                          : '-',
                    ),
                    const SizedBox(height: 10),
                    _DetailLine(
                      icon: Icons.badge_outlined,
                      label: 'Pengalaman',
                      value: provider.yearsExperience != null
                          ? '${provider.yearsExperience} tahun'
                          : '-',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'Layanan',
                      subtitle:
                          'Daftar layanan/spesialisasi yang diajukan provider.',
                    ),
                    const SizedBox(height: 14),
                    if (provider.specializations.isEmpty)
                      const AppMessageState(
                        title: 'Layanan belum dilengkapi',
                        message:
                            'Provider belum mencantumkan spesialisasi layanan.',
                        icon: Icons.design_services_outlined,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: provider.specializations
                            .map((item) => Chip(label: Text(item.name)))
                            .toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'Jadwal Aktif',
                      subtitle:
                          'Jam layanan provider yang aktif untuk kebutuhan verifikasi operasional.',
                    ),
                    const SizedBox(height: 14),
                    if (activeAvailabilities.isEmpty)
                      const AppMessageState(
                        title: 'Jadwal belum tersedia',
                        message:
                            'Provider belum mengisi ketersediaan jadwal aktif.',
                        icon: Icons.schedule_outlined,
                      )
                    else
                      for (final item in activeAvailabilities) ...[
                        _DetailLine(
                          icon: Icons.access_time_rounded,
                          label: _availabilityDayLabel(item.dayOfWeek),
                          value: AppFormatters.toTimeRange(
                            item.startTime,
                            item.endTime,
                          ),
                        ),
                        if (item != activeAvailabilities.last)
                          const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'Verifikasi Sertifikasi',
                      subtitle:
                          'Preview sertifikat yang terpasang untuk menilai kelengkapan dan keaslian pengajuan provider.',
                    ),
                    const SizedBox(height: 14),
                    if (certifications.isEmpty)
                      const AppMessageState(
                        title: 'Belum ada sertifikat',
                        message:
                            'Provider ini belum mengunggah sertifikat pendukung.',
                        icon: Icons.workspace_premium_outlined,
                      )
                    else
                      for (final cert in certifications) ...[
                        _CertificatePreviewCard(
                          certificate: cert,
                          statusLabel: _certStatusLabel(
                            cert.verificationStatus,
                          ),
                          statusColor: _certStatusColor(
                            cert.verificationStatus,
                          ),
                          isImageUrl: _isImageUrl(cert.fileUrl),
                          onApprove: () => _verifyCertificate(
                            context,
                            ref,
                            provider,
                            cert,
                            'approved',
                          ),
                          onReject: () => _verifyCertificate(
                            context,
                            ref,
                            provider,
                            cert,
                            'rejected',
                          ),
                        ),
                        if (cert != certifications.last)
                          const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ],
          );
        },
        error: (error, _) => AppMessageState(
          title: 'Gagal memuat pengajuan',
          message: '$error',
        ),
        loading: () => const CenterLoading(),
      ),
    );
  }
}

class _CertificatePreviewCard extends StatelessWidget {
  const _CertificatePreviewCard({
    required this.certificate,
    required this.statusLabel,
    required this.statusColor,
    required this.isImageUrl,
    required this.onApprove,
    required this.onReject,
  });

  final ProviderCertificate certificate;
  final String statusLabel;
  final Color statusColor;
  final bool isImageUrl;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: isImageUrl && certificate.fileUrl.isNotEmpty
                  ? Image.network(
                      certificate.fileUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _CertificateFallback(
                        icon: Icons.description_outlined,
                      ),
                    )
                  : _CertificateFallback(icon: Icons.description_outlined),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        certificate.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    AppStatusPill(label: statusLabel, color: statusColor),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Diunggah ${AppFormatters.toDateString(certificate.uploadedAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (certificate.expiresAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Berlaku sampai ${AppFormatters.toDateString(certificate.expiresAt!)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  certificate.fileUrl.isNotEmpty
                      ? certificate.fileUrl
                      : 'File sertifikat belum tersedia',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.mutedInk,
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
                        label: const Text('Tolak Sertifikat'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onApprove,
                        icon: const Icon(Icons.verified_rounded),
                        label: const Text('Verifikasi Sertifikat'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CertificateFallback extends StatelessWidget {
  const _CertificateFallback({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(icon, size: 38, color: AppTheme.brandDeep),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.mutedInk),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.mutedInk,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}