// Tujuan: Menampilkan detail provider yang mengikuti website, termasuk summary provider, sertifikasi dengan preview klik, kategori layanan, ulasan terbaru, dan jadwal tersedia.
// Caller: GoRouter /providers/:id.
// Dependensi: providerDetailProvider, ProviderRepository, model ProviderProfile/ProviderCertificate, AppFormatters, AppPage/AppSectionCard/AppStatusPill, AppTheme.
// Main Functions: ProviderDetailScreen.build, _availabilityDayLabel, _mergeWithSeed, _openCertificatePreview.
// Side Effects: Fetch detail provider + review, menampilkan modal preview sertifikat, dan navigasi ke flow booking.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/certificate.dart';
import '../../models/provider.dart';
import '../../models/review.dart';
import '../../providers/app_providers.dart';
import '../../providers/provider_list_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_ui.dart';

class ProviderDetailScreen extends ConsumerWidget {
  const ProviderDetailScreen({
    super.key,
    required this.providerId,
    this.seedProvider,
  });

  final String providerId;
  final ProviderProfile? seedProvider;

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

  bool _isImageUrl(String url) {
    final normalized = url.toLowerCase();
    return normalized.endsWith('.png') ||
        normalized.endsWith('.jpg') ||
        normalized.endsWith('.jpeg') ||
        normalized.endsWith('.webp');
  }

  void _openCertificatePreview(
    BuildContext context,
    ProviderCertificate certificate,
  ) {
    final canRenderImage = certificate.fileUrl.isNotEmpty &&
        (_isImageUrl(certificate.fileUrl) ||
            certificate.fileUrl.contains('/images/') ||
            certificate.fileUrl.contains('/uploads/'));

    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740, maxHeight: 760),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    certificate.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    certificate.fileUrl.isNotEmpty
                        ? certificate.fileUrl
                        : 'File sertifikat tidak tersedia',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.mutedInk,
                        ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: canRenderImage
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: InteractiveViewer(
                                minScale: 1,
                                maxScale: 4,
                                child: Image.network(
                                  certificate.fileUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (ctx, err, stack) => const Center(
                                    child: Text(
                                      'Gagal memuat preview gambar sertifikat.',
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Text(
                                  'Preview gambar tidak tersedia untuk file ini.\nSilakan buka URL sertifikat untuk melihat dokumen asli.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(providerDetailProvider(providerId));

    return AppPage(
      appBar: AppBar(title: const Text('Detail Provider')),
      child: detailAsync.when(
        data: (rawProvider) {
          final provider = _mergeWithSeed(rawProvider);
          final reviewsFuture = ref
              .read(providerRepositoryProvider)
              .getProviderReviews(provider.id, limit: 3);
          final activeAvailabilities = provider.availabilities
              .where((item) => item.isActive)
              .toList();

          return FutureBuilder<List<ReviewItem>>(
            future: reviewsFuture,
            builder: (context, reviewSnapshot) {
              final reviews = reviewSnapshot.data ?? const <ReviewItem>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 860;
                      final summaryCard = _ProviderSummaryCard(
                        provider: provider,
                      );
                      final detailColumn = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppSectionCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppSectionHeader(
                                  title: 'Tentang Provider',
                                  subtitle:
                                      'Informasi penting untuk membantu Anda memahami profil provider sebelum booking.',
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  provider.bio ??
                                      'Belum ada deskripsi profil provider.',
                                  style: Theme.of(context).textTheme.bodyMedium,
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
                                  title: 'Kategori Layanan',
                                  subtitle:
                                      'Spesialisasi utama yang ditawarkan provider.',
                                ),
                                const SizedBox(height: 14),
                                if (provider.specializations.isEmpty)
                                  const Text('Belum ada spesialisasi.')
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: provider.specializations
                                        .map(
                                          (item) =>
                                              Chip(label: Text(item.name)),
                                        )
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
                                  title: 'Sertifikasi & Kualifikasi',
                                  subtitle:
                                      'Status sertifikasi yang mendukung kredibilitas provider.',
                                ),
                                const SizedBox(height: 14),
                                if (provider.certifications.isEmpty)
                                  const Text(
                                    'Belum ada sertifikat yang terdaftar.',
                                  )
                                else
                                  Column(
                                    children: [
                                      for (final item in provider.certifications) ...[
                                        _CertificationPreviewTile(
                                          certificate: item,
                                          onTap: () =>
                                              _openCertificatePreview(context, item),
                                        ),
                                        if (item != provider.certifications.last)
                                          const SizedBox(height: 10),
                                      ],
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
                                  title: 'Ulasan Terbaru',
                                  subtitle:
                                      'Lihat pengalaman terbaru dari pengguna lain.',
                                ),
                                const SizedBox(height: 14),
                                if (reviewSnapshot.connectionState ==
                                    ConnectionState.waiting)
                                  const CenterLoading()
                                else if (reviews.isEmpty)
                                  const Text('Belum ada ulasan.')
                                else
                                  for (final review in reviews) ...[
                                    _ReviewTile(review: review),
                                    if (review != reviews.last)
                                      const Divider(height: 24),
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
                                  title: 'Jadwal Tersedia',
                                  subtitle:
                                      'Availability aktif provider untuk membantu Anda memilih jam booking.',
                                ),
                                const SizedBox(height: 14),
                                if (activeAvailabilities.isEmpty)
                                  const Text('Belum ada jadwal tersedia.')
                                else
                                  for (final item in activeAvailabilities) ...[
                                    _AvailabilityTile(
                                      label: _availabilityDayLabel(
                                        item.dayOfWeek,
                                      ),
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
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => context.push(
                                '/booking/new?providerId=${provider.id}',
                              ),
                              child: const Text('Pesan layanan'),
                            ),
                          ),
                        ],
                      );

                      if (stacked) {
                        return Column(
                          children: [
                            summaryCard,
                            const SizedBox(height: 16),
                            detailColumn,
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 4, child: summaryCard),
                          const SizedBox(width: 16),
                          Expanded(flex: 7, child: detailColumn),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
        error: (error, _) =>
            AppMessageState(title: 'Gagal memuat provider', message: '$error'),
        loading: () => const CenterLoading(),
      ),
    );
  }
}

class _ProviderSummaryCard extends StatelessWidget {
  const _ProviderSummaryCard({required this.provider});

  final dynamic provider;

  @override
  Widget build(BuildContext context) {
    final initials = provider.fullName
        .toString()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    final location =
        (provider.regencyName ?? '').isNotEmpty &&
            (provider.provinceName ?? '').isNotEmpty
        ? '${provider.regencyName}, ${provider.provinceName}'
        : 'Lokasi belum tersedia';

    return AppSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.brandDark, AppTheme.brand],
              ),
            ),
            child:
                provider.profileImageUrl != null &&
                    provider.profileImageUrl.toString().isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      provider.profileImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _ProviderFallback(
                        initials: initials.isEmpty ? 'PR' : initials,
                      ),
                    ),
                  )
                : _ProviderFallback(
                    initials: initials.isEmpty ? 'PR' : initials,
                  ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (provider.isVerified)
                const AppStatusPill(
                  label: 'Terverifikasi',
                  color: AppTheme.brand,
                ),
              AppStatusPill(
                label:
                    '${provider.avgRating?.toStringAsFixed(1) ?? '0.0'} Rating',
                color: AppTheme.accent,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            provider.fullName,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            provider.baseLocationCity,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          _SummaryLine(
            icon: Icons.workspace_premium_outlined,
            text: provider.yearsExperience != null
                ? 'Pengalaman ${provider.yearsExperience} Tahun'
                : 'Pengalaman belum ditampilkan',
          ),
          const SizedBox(height: 8),
          _SummaryLine(icon: Icons.location_on_outlined, text: location),
          const SizedBox(height: 8),
          _SummaryLine(
            icon: Icons.payments_outlined,
            text: provider.pricePerHour > 0
                ? '${AppFormatters.toIdr(provider.pricePerHour)} / jam'
                : '-',
          ),
          if ((provider.verificationStatus ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            _SummaryLine(
              icon: Icons.verified_outlined,
              text: 'Status verifikasi: ${provider.verificationStatus}',
            ),
          ],
        ],
      ),
    );
  }
}

class _ProviderFallback extends StatelessWidget {
  const _ProviderFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppTheme.mutedInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedInk),
          ),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final ReviewItem review;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var index = 0; index < 5; index++)
              Icon(
                index < review.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: const Color(0xFFF59E0B),
                size: 18,
              ),
            const SizedBox(width: 8),
            Text(
              AppFormatters.toDateString(
                DateTime.tryParse(review.createdAt) ?? DateTime.now(),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        if (review.comment != null && review.comment!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(review.comment!, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    );
  }
}

class _CertificationPreviewTile extends StatelessWidget {
  const _CertificationPreviewTile({
    required this.certificate,
    required this.onTap,
  });

  final ProviderCertificate certificate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = certificate.verificationStatus.toLowerCase();
    final color = switch (status) {
      'verified' || 'approved' => AppTheme.brand,
      'rejected' => const Color(0xFFDC2626),
      _ => AppTheme.accent,
    };
    final label = switch (status) {
      'verified' || 'approved' => 'Terverifikasi',
      'rejected' => 'Ditolak',
      _ => 'Menunggu',
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.workspace_premium_outlined, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                certificate.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            const SizedBox(width: 8),
            AppStatusPill(label: label, color: color),
            const SizedBox(width: 8),
            const Icon(Icons.open_in_full_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityTile extends StatelessWidget {
  const _AvailabilityTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
