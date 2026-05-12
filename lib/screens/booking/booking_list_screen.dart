// Tujuan: Menampilkan riwayat booking user dengan konten yang lebih setara dengan website, termasuk filter status, CTA booking baru, indikator booking yang sudah dinilai, dan kartu booking yang lebih informatif dengan navigasi detail fresh yang tetap menjaga back stack.
// Caller: GoRouter /bookings.
// Dependensi: booking_provider, AppBottomNavigation, AppPage/AppSectionCard/AppMessageState, AppTheme, AppFormatters.
// Main Functions: BookingListScreen.build, _BookingHistoryCard.build, _statusConfig.
// Side Effects: Fetch booking list, fetch daftar booking yang sudah direview untuk indikator UI, refresh data, dan navigasi ke detail booking tanpa mengganti screen asal.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';

class BookingListScreen extends ConsumerWidget {
  const BookingListScreen({super.key});

  ({String label, Color color, Color background}) _statusConfig(String status) {
    switch (status) {
      case 'completed':
        return (
          label: 'Selesai',
          color: AppTheme.brand,
          background: const Color(0xFFF0FDF4),
        );
      case 'pending':
        return (
          label: 'Menunggu',
          color: AppTheme.accent,
          background: const Color(0xFFFFFBEB),
        );
      case 'accepted':
        return (
          label: 'Diterima',
          color: AppTheme.info,
          background: const Color(0xFFEFF6FF),
        );
      case 'cancelled':
        return (
          label: 'Dibatalkan',
          color: AppTheme.mutedInk,
          background: const Color(0xFFF9FAFB),
        );
      case 'rejected':
        return (
          label: 'Ditolak',
          color: const Color(0xFFDC2626),
          background: const Color(0xFFFEF2F2),
        );
      default:
        return (
          label: status,
          color: AppTheme.mutedInk,
          background: const Color(0xFFF9FAFB),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStatus = ref.watch(bookingStatusFilterProvider) ?? 'all';
    final bookingAsync = ref.watch(myBookingListProvider);
    final reviewedIdsAsync = ref.watch(myReviewedBookingIdsProvider);

    return AppPage(
      appBar: AppBar(title: const Text('Booking')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.user,
        currentIndex: 2,
      ),
      child: RefreshIndicator(
        onRefresh: () async => ref.refresh(myBookingListProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Booking',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelola dan pantau status pemesanan layanan Anda.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => context.go('/providers'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Booking Baru'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final status in const [
                    'all',
                    'pending',
                    'accepted',
                    'completed',
                    'cancelled',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(switch (status) {
                          'all' => 'Semua Status',
                          'pending' => 'Menunggu',
                          'accepted' => 'Diterima',
                          'completed' => 'Selesai',
                          'cancelled' => 'Dibatalkan',
                          _ => status,
                        }),
                        selected: selectedStatus == status,
                        onSelected: (_) {
                          ref.read(bookingStatusFilterProvider.notifier).state =
                              status == 'all' ? null : status;
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            bookingAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Icon(
                            Icons.calendar_today_rounded,
                            size: 54,
                            color: AppTheme.brand,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Anda belum melakukan booking',
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Mulai petualangan inklusif Anda dengan memesan pendamping profesional yang siap membantu kapan saja.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => context.go('/providers'),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: const Text('Mulai Booking Sekarang'),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final item in items)
                      _BookingHistoryCard(
                        booking: item,
                        config: _statusConfig(item.status),
                        isReviewed:
                            reviewedIdsAsync.valueOrNull?.contains(item.id) ??
                            false,
                        onTap: () {
                          ref.invalidate(bookingDetailProvider(item.id));
                          context.push('/bookings/${item.id}');
                        },
                      ),
                  ],
                );
              },
              error: (error, _) => AppMessageState(
                title: 'Gagal memuat booking',
                message: '$error',
              ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CenterLoading(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingHistoryCard extends StatelessWidget {
  const _BookingHistoryCard({
    required this.booking,
    required this.config,
    required this.isReviewed,
    required this.onTap,
  });

  final Booking booking;
  final ({String label, Color color, Color background}) config;
  final bool isReviewed;
  final VoidCallback onTap;

  String get _providerName =>
      booking.providerName ?? booking.providerEmail ?? 'Provider';

  String get _bookingLabel =>
      booking.bookingCode.isNotEmpty ? booking.bookingCode : booking.id;

  String get _serviceLabel => booking.serviceTypeName ?? 'Layanan';

  @override
  Widget build(BuildContext context) {
    final dateLabel = booking.bookingDate.isEmpty
        ? 'Tanggal belum tersedia'
        : AppFormatters.toDisplayDateLong(booking.bookingDate);
    final timeLabel = AppFormatters.toTimeRange(
      booking.startTime,
      booking.endTime,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Ink(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: config.color.withValues(alpha: 0.22)),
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: config.background,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: config.color.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Icon(
                        Icons.event_available_rounded,
                        size: 44,
                        color: config.color,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _bookingLabel,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.mutedInk,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _serviceLabel,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _providerName,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (isReviewed) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFFDE68A),
                                ),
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
                    AppStatusPill(label: config.label, color: config.color),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    _MetaLine(icon: Icons.schedule_rounded, text: dateLabel),
                    _MetaLine(icon: Icons.access_time_rounded, text: timeLabel),
                    _MetaLine(
                      icon: Icons.payments_outlined,
                      text: AppFormatters.toIdr(booking.totalPrice),
                    ),
                  ],
                ),
                if ((booking.requestNotes ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Text(
                      booking.requestNotes!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Lihat Detail'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppTheme.mutedInk),
        const SizedBox(width: 6),
        Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedInk),
        ),
      ],
    );
  }
}
