// Tujuan: Menampilkan dashboard user dengan konten yang setara dengan website: hero welcome, statistik booking, kategori layanan, dan riwayat terbaru.
// Caller: GoRouter route /dashboard/user.
// Dependensi: AuthProvider, booking_provider, AppBottomNavigation, AppPage/AppSectionCard/AppStatusPill/AppMessageState, AppTheme.
// Main Functions: UserDashboardScreen.build, _DashboardContent.build, _DashboardStatCard.build, _CategoryTile.build, _RecentBookingRow.build.
// Side Effects: Fetch booking list user dan navigasi ke pencarian provider, halaman booking, dan profil.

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
              trailing: FilledButton.tonal(
                onPressed: () => context.go('/providers'),
                child: const Text('Mulai Cari Provider'),
              ),
            ),
            const SizedBox(height: 20),
            bookingsAsync.when(
              data: (bookings) => _DashboardContent(
                bookings: bookings,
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
    required this.statusColor,
    required this.statusLabel,
  });

  final List<Booking> bookings;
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
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 680;
            if (compact) {
              return Column(
                children: [
                  _DashboardStatCard(
                    label: 'Total Layanan',
                    value: '$totalBookings',
                    icon: Icons.list_alt_rounded,
                    tone: AppTheme.info,
                    background: const Color(0xFFEFF6FF),
                  ),
                  const SizedBox(height: 12),
                  _DashboardStatCard(
                    label: 'Layanan Aktif',
                    value: '$activeBookings',
                    icon: Icons.pending_actions_rounded,
                    tone: AppTheme.accent,
                    background: const Color(0xFFFFFBEB),
                  ),
                  const SizedBox(height: 12),
                  _DashboardStatCard(
                    label: 'Layanan Selesai',
                    value: '$completedBookings',
                    icon: Icons.task_alt_rounded,
                    tone: AppTheme.brand,
                    background: const Color(0xFFF0FDF4),
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(
                  child: _DashboardStatCard(
                    label: 'Total Layanan',
                    value: '$totalBookings',
                    icon: Icons.list_alt_rounded,
                    tone: AppTheme.info,
                    background: const Color(0xFFEFF6FF),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DashboardStatCard(
                    label: 'Layanan Aktif',
                    value: '$activeBookings',
                    icon: Icons.pending_actions_rounded,
                    tone: AppTheme.accent,
                    background: const Color(0xFFFFFBEB),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DashboardStatCard(
                    label: 'Layanan Selesai',
                    value: '$completedBookings',
                    icon: Icons.task_alt_rounded,
                    tone: AppTheme.brand,
                    background: const Color(0xFFF0FDF4),
                  ),
                ),
              ],
            );
          },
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
          crossAxisCount: MediaQuery.sizeOf(context).width >= 900 ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.94,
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
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: _HistoryHeader(),
                ),
                for (final booking in recentBookings) ...[
                  _RecentBookingRow(
                    booking: booking,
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
    return AppSectionCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: tone, size: 28),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.brandDeep, AppTheme.brand],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brand.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const Spacer(),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.84),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700);

    return Row(
      children: [
        Expanded(flex: 4, child: Text('Provider', style: style)),
        Expanded(flex: 3, child: Text('Layanan', style: style)),
        Expanded(flex: 2, child: Text('Tanggal', style: style)),
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text('Status', style: style),
          ),
        ),
      ],
    );
  }
}

class _RecentBookingRow extends StatelessWidget {
  const _RecentBookingRow({
    required this.booking,
    required this.statusColor,
    required this.statusLabel,
  });

  final Booking booking;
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
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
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
                  child: Text(
                    _providerName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              booking.serviceTypeName ?? 'Layanan Pendampingan',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppTheme.ink),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(date, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: AppStatusPill(label: statusLabel, color: statusColor),
            ),
          ),
        ],
      ),
    );
  }
}
