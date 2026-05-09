// Tujuan: Menampilkan dashboard provider yang selaras dengan konten web, berfokus pada statistik, rating, pusat booking bertab, dan aksi operasional dengan hierarki visual yang lebih jelas termasuk detail booking bottom sheet yang lebih lengkap.
// Caller: GoRouter /dashboard/provider dengan query tab.
// Dependensi: booking_provider, provider_dashboard_provider, BookingRepository, AppBottomNavigation.
// Main Functions: ProviderDashboardScreen.build, _currentTab, _currentBookingPanel, _handleAccept, _handleReject, _handleComplete, _loadBookingDetailData, _ProviderHome, _ProviderBookingHub.
// Side Effects: Fetch booking provider, profil provider, detail/history booking provider, serta update status booking.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/booking.dart';
import '../../models/provider.dart';
import '../../providers/app_providers.dart';
import '../../providers/booking_provider.dart';
import '../../providers/provider_dashboard_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/booking_card.dart';

class ProviderDashboardScreen extends ConsumerWidget {
  const ProviderDashboardScreen({super.key});

  int _currentTab(BuildContext context) {
    return int.tryParse(
          GoRouterState.of(context).uri.queryParameters['tab'] ?? '',
        )?.clamp(0, 1) ??
        0;
  }

  int _currentBookingPanel(BuildContext context) {
    final panel = GoRouterState.of(context).uri.queryParameters['panel'];
    return panel == 'history' ? 1 : 0;
  }

  double _sumCompletedRevenue(List<Booking> bookings) {
    return bookings
        .where((item) => item.status == 'completed')
        .fold(0, (sum, item) => sum + item.totalPrice);
  }

  List<Booking> _sortActiveBookings(List<Booking> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      final statusDelta = _statusPriority(
        a.status,
      ).compareTo(_statusPriority(b.status));
      if (statusDelta != 0) {
        return statusDelta;
      }

      final dateDelta = _parseDate(
        a.bookingDate,
      ).compareTo(_parseDate(b.bookingDate));
      if (dateDelta != 0) {
        return dateDelta;
      }

      return _parseDate(b.createdAt).compareTo(_parseDate(a.createdAt));
    });
    return sorted;
  }

  List<Booking> _sortHistoryBookings(List<Booking> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      final bookingDateDelta = _parseDate(
        b.bookingDate,
      ).compareTo(_parseDate(a.bookingDate));
      if (bookingDateDelta != 0) {
        return bookingDateDelta;
      }

      return _parseDate(b.createdAt).compareTo(_parseDate(a.createdAt));
    });
    return sorted;
  }

  Future<void> _handleAccept(
    BuildContext context,
    WidgetRef ref,
    String bookingId,
  ) async {
    try {
      await ref.read(bookingRepositoryProvider).acceptBooking(bookingId);
      ref.invalidate(myBookingListProvider);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking berhasil diterima')),
      );
    } catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menerima booking: $e')));
    }
  }

  Future<void> _handleComplete(
    BuildContext context,
    WidgetRef ref,
    String bookingId,
  ) async {
    try {
      await ref.read(bookingRepositoryProvider).completeBooking(bookingId);
      ref.invalidate(myBookingListProvider);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking berhasil diselesaikan')),
      );
    } catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyelesaikan booking: $e')),
      );
    }
  }

  Future<void> _handleReject(
    BuildContext context,
    WidgetRef ref,
    String bookingId,
    String reason,
  ) async {
    try {
      await ref
          .read(bookingRepositoryProvider)
          .rejectBooking(bookingId, reason: reason);
      ref.invalidate(myBookingListProvider);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Booking berhasil ditolak')));
    } catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menolak booking: $e')));
    }
  }

  Future<BookingCardDetailData> _loadBookingDetailData(
    WidgetRef ref,
    String bookingId,
  ) async {
    final repo = ref.read(bookingRepositoryProvider);
    final results = await Future.wait([
      repo.getBookingDetail(bookingId),
      repo.getBookingHistory(bookingId),
    ]);
    return BookingCardDetailData(
      booking: results[0] as Booking,
      histories: results[1] as List<BookingStatusHistory>,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = _currentTab(context);
    final bookingsAsync = ref.watch(myBookingListProvider);
    final profileAsync = ref.watch(currentProviderProfileProvider);

    return AppPage(
      appBar: AppBar(
        title: Text(switch (currentTab) {
          1 => 'Kelola Booking',
          _ => 'Dashboard Provider',
        }),
      ),
      bottomNavigationBar: AppBottomNavigation(
        role: AppNavRole.provider,
        currentIndex: currentTab,
      ),
      child: bookingsAsync.when(
        data: (bookings) {
          final activeItems = _sortActiveBookings(
            bookings
                .where(
                  (item) =>
                      item.status == 'pending' || item.status == 'accepted',
                )
                .toList(),
          );
          final historyItems = _sortHistoryBookings(
            bookings
                .where(
                  (item) =>
                      item.status == 'completed' ||
                      item.status == 'cancelled' ||
                      item.status == 'rejected',
                )
                .toList(),
          );

          return switch (currentTab) {
            1 => _ProviderBookingHub(
              initialPanel: _currentBookingPanel(context),
              activeItems: activeItems,
              historyItems: historyItems,
              onAccept: (bookingId) => _handleAccept(context, ref, bookingId),
              onReject: (bookingId, reason) =>
                  _handleReject(context, ref, bookingId, reason),
              onComplete: (bookingId) =>
                  _handleComplete(context, ref, bookingId),
              onLoadDetail: (bookingId) =>
                  _loadBookingDetailData(ref, bookingId),
            ),
            _ => _ProviderHome(
              bookings: bookings,
              revenue: _sumCompletedRevenue(bookings),
              profileAsync: profileAsync,
            ),
          };
        },
        error: (error, _) => AppMessageState(
          title: 'Gagal memuat dashboard provider',
          message: '$error',
        ),
        loading: () => const CenterLoading(),
      ),
    );
  }
}

class _ProviderHome extends StatelessWidget {
  const _ProviderHome({
    required this.bookings,
    required this.revenue,
    required this.profileAsync,
  });

  final List<Booking> bookings;
  final double revenue;
  final AsyncValue<ProviderProfile> profileAsync;

  @override
  Widget build(BuildContext context) {
    final total = bookings.length;
    final pending = bookings.where((item) => item.status == 'pending').length;
    final accepted = bookings.where((item) => item.status == 'accepted').length;
    final completed = bookings
        .where((item) => item.status == 'completed')
        .length;
    final recent = [...bookings]
      ..sort(
        (a, b) => _parseDate(b.createdAt).compareTo(_parseDate(a.createdAt)),
      );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        profileAsync.when(
          data: (profile) => _ProviderHero(
            profile: profile,
            pendingCount: pending,
            acceptedCount: accepted,
          ),
          error: (_, _) => const SizedBox.shrink(),
          loading: () => const SizedBox.shrink(),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _DashboardStatCard(
                label: 'Total Booking',
                value: '$total',
                caption: 'Semua layanan',
                icon: Icons.book_online_rounded,
                tone: AppTheme.info,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardStatCard(
                label: 'Menunggu',
                value: '$pending',
                caption: 'Perlu respons',
                icon: Icons.pending_actions_rounded,
                tone: AppTheme.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DashboardStatCard(
                label: 'Diterima',
                value: '$accepted',
                caption: 'Sedang berjalan',
                icon: Icons.check_circle_rounded,
                tone: AppTheme.brand,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DashboardStatCard(
                label: 'Selesai',
                value: '$completed',
                caption: 'Tuntas',
                icon: Icons.task_alt_rounded,
                tone: AppTheme.mutedInk,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _EarningsCard(revenue: revenue),
        const SizedBox(height: 20),
        profileAsync.when(
          data: (profile) => _RatingCard(profile: profile),
          error: (_, _) => const SizedBox.shrink(),
          loading: () => const SizedBox.shrink(),
        ),
        const SizedBox(height: 20),
        _RecentRequestSummary(
          bookings: recent.take(5).toList(),
          pendingCount: pending,
          acceptedCount: accepted,
        ),
        const SizedBox(height: 20),
        const _SupportBanner(),
      ],
    );
  }
}

class _ProviderHero extends StatelessWidget {
  const _ProviderHero({
    required this.profile,
    required this.pendingCount,
    required this.acceptedCount,
  });

  final ProviderProfile profile;
  final int pendingCount;
  final int acceptedCount;

  @override
  Widget build(BuildContext context) {
    final initials = profile.fullName.isEmpty
        ? 'PR'
        : profile.fullName
              .split(' ')
              .take(2)
              .map((part) => part.substring(0, 1).toUpperCase())
              .join();

    return AppHeroPanel(
      badge: profile.isVerified ? 'Terverifikasi' : 'Profil ditinjau',
      title: 'Selamat datang kembali, ${profile.fullName}',
      subtitle: pendingCount > 0
          ? 'Ada $pendingCount booking yang menunggu respons Anda hari ini.'
          : acceptedCount > 0
          ? '$acceptedCount layanan sedang berjalan. Jaga kualitas layanan tetap konsisten.'
          : 'Dashboard Anda siap dipakai untuk menerima dan mengelola layanan baru.',
      trailing: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Center(
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  const _DashboardStatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.tone,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: tone, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  const _EarningsCard({required this.revenue});

  final double revenue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.brand, AppTheme.brandDeep],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brand.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Pendapatan',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  AppFormatters.toIdr(revenue),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.payments_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.profile});

  final ProviderProfile profile;

  @override
  Widget build(BuildContext context) {
    final rating = profile.avgRating ?? 5;
    final totalReviews = profile.totalReviews ?? 0;

    return AppSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rating Provider',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.star_rounded, color: AppTheme.accent),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w900,
                    ),
                    children: [
                      TextSpan(text: rating.toStringAsFixed(1)),
                      TextSpan(
                        text: ' / 5.0',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: AppTheme.mutedInk),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final filled = index < rating.floor();
                    return Icon(
                      filled ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: AppTheme.accent,
                      size: 24,
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Text(
                  totalReviews > 0
                      ? 'Berdasarkan $totalReviews ulasan dari pasien terverifikasi.'
                      : 'Belum ada ulasan masuk, tapi profil Anda siap tampil meyakinkan.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _RatingBar(label: '5', widthFactor: 0.92),
          const SizedBox(height: 10),
          const _RatingBar(label: '4', widthFactor: 0.06),
          const SizedBox(height: 10),
          const _RatingBar(label: '3', widthFactor: 0.02),
        ],
      ),
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.label, required this.widthFactor});

  final String label;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 18,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: widthFactor,
              minHeight: 8,
              backgroundColor: AppTheme.border,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.brand),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentRequestSummary extends StatelessWidget {
  const _RecentRequestSummary({
    required this.bookings,
    required this.pendingCount,
    required this.acceptedCount,
  });

  final List<Booking> bookings;
  final int pendingCount;
  final int acceptedCount;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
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
                      'Permintaan Booking Terbaru',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelola antrean pasien terbaru Anda dari ringkasan ini.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    context.go('/dashboard/provider?tab=1&panel=request'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Lihat semua'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (bookings.isEmpty)
            const AppMessageState(
              title: 'Belum ada antrean tambahan',
              message:
                  'Begitu ada booking baru, ringkasan antreannya akan muncul di sini.',
              icon: Icons.inbox_outlined,
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Menunggu',
                      value: '$pendingCount',
                      tone: AppTheme.accent,
                    ),
                  ),
                  Container(width: 1, height: 32, color: AppTheme.border),
                  Expanded(
                    child: _MiniStat(
                      label: 'Berjalan',
                      value: '$acceptedCount',
                      tone: AppTheme.brand,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final item in bookings) ...[
              _RecentBookingTile(booking: item),
              if (item != bookings.last) const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: tone,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _RecentBookingTile extends StatelessWidget {
  const _RecentBookingTile({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final code = booking.bookingCode.isNotEmpty
        ? booking.bookingCode
        : booking.id.substring(0, booking.id.length.clamp(0, 8)).toUpperCase();
    final customerName =
        booking.userName ?? booking.userEmail ?? 'Pemesan belum diketahui';
    final initials = _initialsFromName(customerName, fallback: 'PM');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Center(
              child: Text(
                initials,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.brandDeep,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Booking #$code',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.history_rounded,
                      size: 14,
                      color: AppTheme.mutedInk,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _timeAgoLabel(booking.createdAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppStatusPill(
                label: _statusLabel(booking.status),
                color: _statusColor(booking.status),
              ),
              const SizedBox(height: 8),
              Text(
                booking.serviceTypeName ?? 'Layanan',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SupportBanner extends StatelessWidget {
  const _SupportBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: AppTheme.info,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Butuh Bantuan Teknis?',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF1E3A8A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tim dukungan siap membantu kendala operasional agar layanan Anda tetap lancar.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF1D4ED8),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.info,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Fitur hubungi support segera hadir.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.headset_mic_rounded),
                  label: const Text('Hubungi support'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderBookingHub extends StatelessWidget {
  const _ProviderBookingHub({
    required this.initialPanel,
    required this.activeItems,
    required this.historyItems,
    required this.onAccept,
    required this.onReject,
    required this.onComplete,
    required this.onLoadDetail,
  });

  final int initialPanel;
  final List<Booking> activeItems;
  final List<Booking> historyItems;
  final Future<void> Function(String bookingId) onAccept;
  final Future<void> Function(String bookingId, String reason) onReject;
  final Future<void> Function(String bookingId) onComplete;
  final Future<BookingCardDetailData> Function(String bookingId) onLoadDetail;

  @override
  Widget build(BuildContext context) {
    final pendingCount = activeItems
        .where((item) => item.status == 'pending')
        .length;
    final acceptedCount = activeItems
        .where((item) => item.status == 'accepted')
        .length;
    final completedCount = historyItems
        .where((item) => item.status == 'completed')
        .length;

    return DefaultTabController(
      key: ValueKey(initialPanel),
      length: 2,
      initialIndex: initialPanel.clamp(0, 1),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ListView(
          children: [
            AppHeroPanel(
              badge: 'Booking',
              title: 'Kelola request dan riwayat dari satu tempat',
              subtitle: pendingCount > 0
                  ? 'Ada $pendingCount request yang perlu Anda respons. Antrean aktif ditampilkan lebih dulu agar tindak lanjut terasa cepat.'
                  : 'Semua booking provider terkumpul di satu ruang kerja, jadi request aktif dan arsip layanan tetap mudah dilacak.',
              trailing: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _BookingSnapshotRow(
              totalActive: activeItems.length,
              pendingCount: pendingCount,
              acceptedCount: acceptedCount,
              completedCount: completedCount,
              historyCount: historyItems.length,
            ),
            const SizedBox(height: 20),
            AppSectionCard(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    const AppSectionHeader(
                      title: 'Pusat booking provider',
                      subtitle:
                          'Gunakan tab request untuk aksi cepat, lalu buka riwayat saat Anda ingin meninjau layanan yang sudah selesai atau dibatalkan.',
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ContextChip(
                            icon: Icons.flash_on_rounded,
                            label: pendingCount > 0
                                ? '$pendingCount perlu respons'
                                : 'Antrean terkendali',
                            tone: pendingCount > 0
                                ? AppTheme.accent
                                : AppTheme.brand,
                          ),
                          _ContextChip(
                            icon: Icons.history_rounded,
                            label: '${historyItems.length} arsip layanan',
                            tone: AppTheme.info,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: TabBar(
                        labelPadding: const EdgeInsets.symmetric(vertical: 8),
                        tabs: [
                          Tab(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.inbox_rounded, size: 18),
                                const SizedBox(width: 8),
                                Text('Request (${activeItems.length})'),
                              ],
                            ),
                          ),
                          Tab(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.history_rounded, size: 18),
                                const SizedBox(width: 8),
                                Text('Riwayat (${historyItems.length})'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      // constrain TabBarView so it can render inside a scrolling ListView
                      height: MediaQuery.of(context).size.height * 0.55,
                      child: TabBarView(
                        children: [
                          _ProviderBookingPanelList(
                            items: activeItems,
                            emptyTitle: 'Tidak ada request aktif',
                            emptyMessage:
                                'Booking baru atau layanan yang sedang berjalan akan tampil di sini.',
                            onReject: onReject,
                            onLoadDetail: onLoadDetail,
                            actionBuilder: (booking) => Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: booking.status == 'pending'
                                        ? () => onAccept(booking.id)
                                        : () => onComplete(booking.id),
                                    icon: Icon(
                                      booking.status == 'pending'
                                          ? Icons.check_circle_outline
                                          : Icons.task_alt_rounded,
                                    ),
                                    label: Text(
                                      booking.status == 'pending'
                                          ? 'Terima'
                                          : 'Selesaikan',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _ProviderBookingPanelList(
                            items: historyItems,
                            emptyTitle: 'Belum ada riwayat',
                            emptyMessage:
                                'Riwayat layanan yang selesai, dibatalkan, atau ditolak akan terkumpul di sini.',
                            onLoadDetail: onLoadDetail,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BookingSnapshotRow extends StatelessWidget {
  const _BookingSnapshotRow({
    required this.totalActive,
    required this.pendingCount,
    required this.acceptedCount,
    required this.completedCount,
    required this.historyCount,
  });

  final int totalActive;
  final int pendingCount;
  final int acceptedCount;
  final int completedCount;
  final int historyCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 180,
            child: _BookingSnapshotCard(
              label: 'Request Aktif',
              value: '$totalActive',
              note: pendingCount > 0 ? '$pendingCount menunggu' : 'Siap ditinjau',
              icon: Icons.inbox_rounded,
              tone: AppTheme.accent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 180,
            child: _BookingSnapshotCard(
              label: 'Diterima',
              value: '$acceptedCount',
              note: 'Sedang berjalan',
              icon: Icons.check_circle_rounded,
              tone: AppTheme.brand,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 180,
            child: _BookingSnapshotCard(
              label: 'Riwayat',
              value: '$historyCount',
              note: '$completedCount selesai',
              icon: Icons.history_rounded,
              tone: AppTheme.info,
            ),
          ),
        ),
      ],
    );
  }
}

class _BookingSnapshotCard extends StatelessWidget {
  const _BookingSnapshotCard({
    required this.label,
    required this.value,
    required this.note,
    required this.icon,
    required this.tone,
  });

  final String label;
  final String value;
  final String note;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: tone, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ContextChip extends StatelessWidget {
  const _ContextChip({
    required this.icon,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tone),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: tone,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

DateTime _parseDate(String raw) {
  return DateTime.tryParse(raw)?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0);
}

String _timeAgoLabel(String raw) {
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) {
    return 'Waktu belum tersedia';
  }

  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) {
    return 'Baru saja';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} menit yang lalu';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} jam yang lalu';
  }
  return '${diff.inDays} hari yang lalu';
}

int _statusPriority(String status) {
  switch (status) {
    case 'pending':
      return 0;
    case 'accepted':
      return 1;
    default:
      return 2;
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'Menunggu';
    case 'accepted':
      return 'Diterima';
    case 'completed':
      return 'Selesai';
    case 'cancelled':
      return 'Dibatalkan';
    case 'rejected':
      return 'Ditolak';
    default:
      return status;
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'pending':
      return AppTheme.accent;
    case 'accepted':
      return AppTheme.brand;
    case 'completed':
      return AppTheme.info;
    case 'cancelled':
    case 'rejected':
      return AppTheme.mutedInk;
    default:
      return AppTheme.mutedInk;
  }
}

class _ProviderBookingPanelList extends StatelessWidget {
  const _ProviderBookingPanelList({
    required this.items,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onLoadDetail,
    this.onReject,
    this.actionBuilder,
  });

  final List<Booking> items;
  final String emptyTitle;
  final String emptyMessage;
  final Future<BookingCardDetailData> Function(String bookingId) onLoadDetail;
  final Future<void> Function(String bookingId, String reason)? onReject;
  final Widget Function(Booking booking)? actionBuilder;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (items.isEmpty)
          AppMessageState(
            title: emptyTitle,
            message: emptyMessage,
            icon: Icons.inbox_outlined,
          )
        else
          for (final item in items) ...[
            BookingCard(
              booking: item,
              audience: BookingCardAudience.provider,
              onLoadDetail: () => onLoadDetail(item.id),
              onReject: onReject == null
                  ? null
                  : (reason) => onReject!(item.id, reason),
            ),
            if (actionBuilder != null) ...[
              const SizedBox(height: 6),
              actionBuilder!(item),
            ],
            if (item != items.last) const SizedBox(height: 12),
          ],
      ],
    );
  }
}

String _initialsFromName(String value, {required String fallback}) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return fallback;
  }

  final parts = trimmed
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return fallback;
  }

  final initials = parts
      .take(2)
      .map((part) => part.substring(0, 1).toUpperCase())
      .join();
  return initials.isEmpty ? fallback : initials;
}
