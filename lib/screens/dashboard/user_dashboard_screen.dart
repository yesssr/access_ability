// Tujuan: Menampilkan dashboard user dengan konten yang setara dengan website: hero welcome, statistik booking, kategori layanan, dan riwayat terbaru dalam layout yang lebih native untuk mobile dengan navigasi detail booking yang tetap menjaga back stack serta indikator booking yang sudah dinilai.
// Caller: GoRouter route /dashboard/user.
// Dependensi: AuthProvider, booking_provider, AppBottomNavigation, AppPage/AppSectionCard/AppStatusPill/AppMessageState, AppTheme.
// Main Functions: UserDashboardScreen.build, _DashboardContent.build, _DashboardStatCard.build, _QuickActionStrip.build, _CategoryTile.build, _RecentBookingCard.build.
// Side Effects: Fetch booking list user, fetch daftar booking yang sudah direview untuk indikator UI, dan navigasi ke pencarian provider, halaman booking, detail booking, dan profil dalam komposisi dashboard yang lebih padat untuk layar ponsel.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/booking.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';

class UserDashboardScreen extends ConsumerWidget {
  const UserDashboardScreen({super.key});

  String _statusLabel(String status) {
    switch (status) {
      case 'completed':
        return 'Selesai';
      case 'pending':
        return 'Pending';
      case 'accepted':
        return 'Diterima';
      case 'rejected':
        return 'Ditolak';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'completed':
        return AppTheme.brand;
      case 'pending':
        return AppTheme.accent;
      case 'accepted':
        return AppTheme.info;
      case 'rejected':
        return const Color(0xFFDC2626);
      case 'cancelled':
        return AppTheme.mutedInk;
      default:
        return AppTheme.mutedInk;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final bookingsAsync = ref.watch(myBookingListProvider);
    final reviewedIdsAsync = ref.watch(myReviewedBookingIdsProvider);
    final userName = auth.user?.fullName.isNotEmpty == true
        ? auth.user!.fullName
        : 'User';

    return AppPage(
      appBar: AppBar(title: const Text('Beranda')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.user,
        currentIndex: 0,
      ),
      child: RefreshIndicator(
        onRefresh: () async => ref.refresh(myBookingListProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            AppHeroPanel(
              badge: 'Dashboard User',
              title: 'Selamat datang, $userName',
              subtitle:
                  'Kami menghubungkan Anda dengan penyedia layanan profesional yang siap membantu memenuhi kebutuhan spesifik Anda dengan empati dan keahlian.',
            ),
            const SizedBox(height: 20),
            bookingsAsync.when(
              data: (bookings) => _DashboardContent(
                bookings: bookings,
                reviewedBookingIds:
                    reviewedIdsAsync.valueOrNull ?? const <String>{},
                statusColor: _statusColor,
                statusLabel: _statusLabel,
              ),
              error: (error, _) => AppMessageState(
                title: 'Gagal memuat dashboard',
                message: '$error',
              ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: CenterLoading(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.bookings,
    required this.reviewedBookingIds,
    required this.statusColor,
    required this.statusLabel,
  });

  final List<Booking> bookings;
  final Set<String> reviewedBookingIds;
  final Color Function(String status) statusColor;
  final String Function(String status) statusLabel;

  @override
  Widget build(BuildContext context) {
    final totalBookings = bookings.length;
    final activeBookings = bookings
        .where((item) => item.status == 'pending' || item.status == 'accepted')
        .length;
    final completedBookings = bookings
        .where((item) => item.status == 'completed')
        .length;
    final recentBookings = bookings.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _QuickActionStrip(),
        const SizedBox(height: 20),
        SizedBox(
          height: 156,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              _DashboardStatCard(
                label: 'Total Layanan',
                value: '$totalBookings',
                icon: Icons.list_alt_rounded,
                tone: AppTheme.info,
                background: const Color(0xFFEFF6FF),
              ),
              const SizedBox(width: 12),
              _DashboardStatCard(
                label: 'Layanan Aktif',
                value: '$activeBookings',
                icon: Icons.pending_actions_rounded,
                tone: AppTheme.accent,
                background: const Color(0xFFFFFBEB),
              ),
              const SizedBox(width: 12),
              _DashboardStatCard(
                label: 'Layanan Selesai',
                value: '$completedBookings',
                icon: Icons.task_alt_rounded,
                tone: AppTheme.brand,
                background: const Color(0xFFF0FDF4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AppSectionHeader(
          title: 'Kategori Layanan',
          subtitle: 'Pilih kategori layanan sesuai kebutuhan Anda.',
          action: TextButton(
            onPressed: () => context.go('/providers'),
            child: const Text('Lihat Semua'),
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          // increase height of tiles to avoid subtitle overflow on narrow screens
          childAspectRatio: 0.80,
          children: const [
            _CategoryTile(
              icon: Icons.record_voice_over_rounded,
              title: 'Komunikasi',
              subtitle:
              'Layanan penerjemah bahasa isyarat dan dukungan komunikasi verbal.',
            ),
            _CategoryTile(
              icon: Icons.diversity_3_rounded,
              title: 'Pendampingan',
              subtitle:
              'Dukungan aktivitas harian dan pendampingan di area publik.',
            ),
            _CategoryTile(
              icon: Icons.accessible_rounded,
              title: 'Mobilitas',
              subtitle:
              'Transportasi ramah disabilitas dan bantuan mobilitas fisik.',
            ),
            _CategoryTile(
              icon: Icons.psychology_rounded,
              title: 'Edukasi Dan Terapi',
              subtitle:
                  'Program pelatihan khusus dan sesi terapi berkelanjutan.',
            ),
          ],
        ),
        const SizedBox(height: 24),
        AppSectionCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: AppSectionHeader(
                  title: 'Riwayat Layanan',
                  subtitle: 'Lima booking terbaru Anda ditampilkan di sini.',
                  action: IconButton(
                    onPressed: () => context.go('/bookings'),
                    icon: const Icon(Icons.more_horiz_rounded),
                    tooltip: 'Lihat semua booking',
                  ),
                ),
              ),
              const Divider(height: 1),
              if (recentBookings.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: AppMessageState(
                    title: 'Belum ada riwayat layanan',
                    message:
                        'Setelah Anda membuat booking, ringkasannya akan muncul di sini.',
                    icon: Icons.event_busy_outlined,
                  ),
                )
              else ...[
                for (final booking in recentBookings) ...[
                  _RecentBookingCard(
                    booking: booking,
                    isReviewed: reviewedBookingIds.contains(booking.id),
                    statusColor: statusColor(booking.status),
                    statusLabel: statusLabel(booking.status),
                  ),
                  if (booking != recentBookings.last) const Divider(height: 1),
                ],
              ],
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppTheme.border)),
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.go('/bookings'),
                    child: const Text('Lihat semua riwayat booking'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  const _DashboardStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    required this.background,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 148,
      child: AppSectionCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: tone, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionStrip extends StatelessWidget {
  const _QuickActionStrip();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 360;
        final primary = FilledButton.icon(
          onPressed: () => context.go('/providers'),
          icon: const Icon(Icons.search_rounded),
          label: const Text('Cari Provider'),
        );
        final secondary = OutlinedButton.icon(
          onPressed: () => context.go('/bookings'),
          icon: const Icon(Icons.receipt_long_rounded),
          label: const Text('Riwayat Booking'),
        );

        if (stacked) {
          return Column(
            children: [
              SizedBox(width: double.infinity, child: primary),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: secondary),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: primary),
            const SizedBox(width: 12),
            Expanded(child: secondary),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.brandDeep, AppTheme.brand],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brand.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.84),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentBookingCard extends StatelessWidget {
  const _RecentBookingCard({
    required this.booking,
    required this.isReviewed,
    required this.statusColor,
    required this.statusLabel,
  });

  final Booking booking;
  final bool isReviewed;
  final Color statusColor;
  final String statusLabel;

  String get _providerName => booking.providerName ?? 'Provider';

  String get _initials {
    final parts = _providerName.trim().split(RegExp(r'\s+'));
    final compact = parts
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join();
    return compact.isEmpty ? 'PR' : compact.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final date = booking.bookingDate.isEmpty
        ? '-'
        : AppFormatters.toDisplayDate(booking.bookingDate);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.info.withValues(alpha: 0.12),
                child: Text(
                  _initials,
                  style: const TextStyle(
                    color: AppTheme.info,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _providerName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.serviceTypeName ?? 'Layanan Pendampingan',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppTheme.ink),
                    ),
                    if (isReviewed) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppTheme.accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Sudah dinilai',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: const Color(0xFFB45309),
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              AppStatusPill(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: 16,
                  color: AppTheme.mutedInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    date,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/bookings/${booking.id}'),
                  child: const Text('Detail'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
