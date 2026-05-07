// Tujuan: Menyediakan screen profil provider yang lebih modern, jelas, dan ramah pengguna untuk mengelola identitas layanan, sertifikat, spesialisasi, dan aksi akun seperti logout.
// Caller: GoRouter /provider/profile dan bottom navigation provider.
// Dependensi: authProvider, AppBottomNavigation, booking/provider dashboard providers, AppPage/AppSectionCard/AppStatusPill, profile/certificate/specialization tabs.
// Main Functions: ProviderProfileScreen.build, _buildHeaderSlivers, _handleLogout.
// Side Effects: Menampilkan ringkasan data provider, logout provider, dan meneruskan mutasi profil, sertifikat, serta spesialisasi melalui tab yang dipakai ulang dengan shell tab yang lebih stabil untuk layar mobile.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/provider_dashboard_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';
import '../dashboard/provider_dashboard/certificate_tab.dart';
import '../dashboard/provider_dashboard/profile_tab.dart';
import '../dashboard/provider_dashboard/specialization_tab.dart';

class ProviderProfileScreen extends ConsumerWidget {
  const ProviderProfileScreen({super.key});

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
    if (!context.mounted) {
      return;
    }
    context.go('/auth/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProviderProfileProvider);
    final certificatesAsync = ref.watch(providerCertificatesProvider);
    final specializationsAsync = ref.watch(providerSpecializationsProvider);
    final bookingsAsync = ref.watch(myBookingListProvider);

    final summary = _ProfileSummaryData.fromAsync(
      profileAsync: profileAsync,
      certificatesAsync: certificatesAsync,
      specializationsAsync: specializationsAsync,
      bookingsAsync: bookingsAsync,
    );

    return DefaultTabController(
      length: 3,
      child: AppPage(
        appBar: AppBar(title: const Text('Profil Provider')),
        bottomNavigationBar: const AppBottomNavigation(
          role: AppNavRole.provider,
          currentIndex: 2,
        ),
        child: SafeArea(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) =>
                _buildHeaderSlivers(context, ref, summary),
            body: const TabBarView(
              children: [
                _ProfileTabShell(
                  title: 'Informasi inti dan jadwal',
                  subtitle:
                      'Perbarui harga, pengalaman, kota layanan, dan ketersediaan kerja Anda.',
                  child: ProfileTab(),
                ),
                _ProfileTabShell(
                  title: 'Dokumen profesional',
                  subtitle:
                      'Simpan sertifikat agar profil terasa lebih terpercaya bagi calon pengguna.',
                  child: CertificateTab(),
                ),
                _ProfileTabShell(
                  title: 'Layanan yang ditawarkan',
                  subtitle:
                      'Atur spesialisasi yang benar-benar ingin Anda tonjolkan di profil publik.',
                  child: SpecializationTab(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildHeaderSlivers(
    BuildContext context,
    WidgetRef ref,
    _ProfileSummaryData summary,
  ) {
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        sliver: SliverList.list(
          children: [
            _ProfileHero(summary: summary),
            const SizedBox(height: 16),
            SizedBox(
              height: 104,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _ProfileStatCard(
                    label: 'Status',
                    value: summary.statusLabel,
                    icon: Icons.verified_user_outlined,
                    tone: summary.statusTone,
                  ),
                  const SizedBox(width: 12),
                  _ProfileStatCard(
                    label: 'Rating',
                    value: summary.ratingLabel,
                    icon: Icons.star_rounded,
                    tone: AppTheme.accent,
                  ),
                  const SizedBox(width: 12),
                  _ProfileStatCard(
                    label: 'Sertifikat',
                    value: '${summary.certificateCount}',
                    icon: Icons.workspace_premium_outlined,
                    tone: AppTheme.info,
                  ),
                  const SizedBox(width: 12),
                  _ProfileStatCard(
                    label: 'Spesialisasi',
                    value: '${summary.specializationCount}',
                    icon: Icons.medical_services_outlined,
                    tone: AppTheme.brand,
                  ),
                  const SizedBox(width: 12),
                  _ProfileStatCard(
                    label: 'Selesai',
                    value: '${summary.completedBookingCount}',
                    icon: Icons.task_alt_rounded,
                    tone: AppTheme.brandDeep,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppSectionCard(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Kelola Profil Profesional',
                    subtitle:
                        'Pilih area yang ingin Anda perbarui. Informasi paling penting diletakkan terpisah agar tidak membingungkan.',
                  ),
                  const SizedBox(height: 14),
                  const _ProfileTabs(),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _handleLogout(context, ref),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Keluar dari akun'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ];
  }
}

class _ProfileSummaryData {
  const _ProfileSummaryData({
    required this.displayName,
    required this.location,
    required this.email,
    required this.phone,
    required this.statusLabel,
    required this.statusTone,
    required this.ratingLabel,
    required this.priceLabel,
    required this.experienceLabel,
    required this.certificateCount,
    required this.specializationCount,
    required this.completedBookingCount,
    this.profileImageUrl,
  });

  final String displayName;
  final String location;
  final String email;
  final String phone;
  final String statusLabel;
  final Color statusTone;
  final String ratingLabel;
  final String priceLabel;
  final String experienceLabel;
  final int certificateCount;
  final int specializationCount;
  final int completedBookingCount;
  final String? profileImageUrl;

  static _ProfileSummaryData fromAsync({
    required AsyncValue<dynamic> profileAsync,
    required AsyncValue<dynamic> certificatesAsync,
    required AsyncValue<dynamic> specializationsAsync,
    required AsyncValue<dynamic> bookingsAsync,
  }) {
    final profile = profileAsync.valueOrNull;
    final certificates = certificatesAsync.valueOrNull;
    final specializations = specializationsAsync.valueOrNull;
    final bookings = bookingsAsync.valueOrNull;

    final completedCount = bookings is List
        ? bookings.where((item) => item.status == 'completed').length
        : 0;

    if (profile == null) {
      return const _ProfileSummaryData(
        displayName: 'Profil provider',
        location: 'Memuat lokasi...',
        email: 'Memuat email...',
        phone: 'Memuat nomor...',
        statusLabel: 'Memuat',
        statusTone: AppTheme.mutedInk,
        ratingLabel: '-',
        priceLabel: 'Memuat harga',
        experienceLabel: 'Memuat pengalaman',
        certificateCount: 0,
        specializationCount: 0,
        completedBookingCount: 0,
      );
    }

    final statusLabel = profile.isVerified ? 'Terverifikasi' : 'Perlu ditinjau';
    final statusTone = profile.isVerified ? AppTheme.brand : AppTheme.accent;

    return _ProfileSummaryData(
      displayName: profile.fullName,
      location: profile.regencyName ?? profile.baseLocationCity,
      email: profile.email ?? 'Email belum tersedia',
      phone: profile.phoneNumber ?? 'Nomor belum tersedia',
      statusLabel: statusLabel,
      statusTone: statusTone,
      ratingLabel: profile.avgRating != null
          ? profile.avgRating!.toStringAsFixed(1)
          : '-',
      priceLabel: AppFormatters.toIdr(profile.pricePerHour),
      experienceLabel: profile.yearsExperience != null
          ? '${profile.yearsExperience} tahun pengalaman'
          : 'Pengalaman belum diisi',
      certificateCount: certificates is List ? certificates.length : 0,
      specializationCount: specializations is List ? specializations.length : 0,
      completedBookingCount: completedCount,
      profileImageUrl: profile.profileImageUrl,
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.summary});

  final _ProfileSummaryData summary;

  @override
  Widget build(BuildContext context) {
    final initials = summary.displayName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.substring(0, 1).toUpperCase())
        .join();

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 380;
        return Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.brandDark, AppTheme.brandDeep, AppTheme.brand],
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brand.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    backgroundImage:
                        summary.profileImageUrl != null &&
                            summary.profileImageUrl!.isNotEmpty
                        ? NetworkImage(summary.profileImageUrl!)
                        : null,
                    child:
                        summary.profileImageUrl == null ||
                            summary.profileImageUrl!.isEmpty
                        ? Text(
                            initials.isEmpty ? 'PR' : initials,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            summary.statusLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          summary.displayName,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          summary.location,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.84),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                child: Column(
                  children: compact
                      ? [
                          _HeroInfoItem(
                            label: 'Harga',
                            value: summary.priceLabel,
                          ),
                          const SizedBox(height: 12),
                          _HeroInfoItem(
                            label: 'Pengalaman',
                            value: summary.experienceLabel,
                          ),
                          const SizedBox(height: 12),
                          _HeroInfoItem(label: 'Email', value: summary.email),
                          const SizedBox(height: 12),
                          _HeroInfoItem(
                            label: 'Telepon',
                            value: summary.phone,
                          ),
                        ]
                      : [
                          Row(
                            children: [
                              Expanded(
                                child: _HeroInfoItem(
                                  label: 'Harga',
                                  value: summary.priceLabel,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HeroInfoItem(
                                  label: 'Pengalaman',
                                  value: summary.experienceLabel,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _HeroInfoItem(
                                  label: 'Email',
                                  value: summary.email,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _HeroInfoItem(
                                  label: 'Telepon',
                                  value: summary.phone,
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
      },
    );
  }
}

class _HeroInfoItem extends StatelessWidget {
  const _HeroInfoItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.72),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 138,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: tone),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: tone == AppTheme.mutedInk ? AppTheme.ink : null,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ProfileTabs extends StatelessWidget {
  const _ProfileTabs();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const TabBar(
        isScrollable: true,
        tabs: [
          Tab(
            child: Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 18),
                SizedBox(width: 8),
                Text('Profil & Jadwal'),
              ],
            ),
          ),
          Tab(
            child: Row(
              children: [
                Icon(Icons.workspace_premium_outlined, size: 18),
                SizedBox(width: 8),
                Text('Sertifikat'),
              ],
            ),
          ),
          Tab(
            child: Row(
              children: [
                Icon(Icons.medical_services_outlined, size: 18),
                SizedBox(width: 8),
                Text('Spesialisasi'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTabShell extends StatelessWidget {
  const _ProfileTabShell({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: AppSectionCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: AppSectionHeader(title: title, subtitle: subtitle),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
