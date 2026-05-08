// Tujuan: Menampilkan kartu booking yang lebih rapi, proporsional, dengan mode tampilan user/provider, akses detail cepat melalui klik atau bottom sheet, timeline detail provider yang lebih lengkap, link lokasi Google Maps yang bisa dibuka provider, dan hierarki warna aksi yang lebih konsisten.
// Caller: BookingListScreen dan ProviderDashboardScreen.
// Dependensi: Booking, AppFormatters, AppSectionCard, AppStatusPill, AppTheme, url_launcher.
// Main Functions: BookingCard.build, _handleTap, _googleMapsUrl, _openGoogleMaps.
// Side Effects: Menampilkan bottom sheet detail booking saat kartu diketuk tanpa handler navigasi eksternal, dapat memicu fetch detail/history booking, membuka Google Maps dari detail provider, dan dapat memicu aksi reject provider dengan alignment tile ringkas serta warna aksi yang konsisten.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/booking.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'app_ui.dart';

enum BookingCardAudience { user, provider }

class BookingCardDetailData {
  const BookingCardDetailData({required this.booking, required this.histories});

  final Booking booking;
  final List<BookingStatusHistory> histories;
}

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
    this.onReject,
    this.onLoadDetail,
    this.audience = BookingCardAudience.user,
  });

  final Booking booking;
  final VoidCallback? onTap;
  final Future<void> Function(String reason)? onReject;
  final Future<BookingCardDetailData> Function()? onLoadDetail;
  final BookingCardAudience audience;

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return AppTheme.info;
      case 'completed':
        return AppTheme.brand;
      case 'cancelled':
      case 'rejected':
        return AppTheme.mutedInk;
      default:
        return AppTheme.accent;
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

  String _sheetStatusLabel(
    String status, {
    BookingStatusHistory? terminalHistory,
  }) {
    if (status == 'rejected') {
      return 'Ditolak';
    }
    if (status == 'cancelled' &&
        terminalHistory?.changedByUser?.role?.toLowerCase() == 'provider') {
      return 'Ditolak';
    }
    return _statusLabel(status);
  }

  Color _sheetStatusColor(
    String status, {
    BookingStatusHistory? terminalHistory,
  }) {
    if (status == 'rejected' ||
        (status == 'cancelled' &&
            terminalHistory?.changedByUser?.role?.toLowerCase() ==
                'provider')) {
      return const Color(0xFFDC2626);
    }
    return _statusColor(status);
  }

  BookingStatusHistory? _latestTerminalHistory(
    List<BookingStatusHistory> histories,
  ) {
    for (final item in histories.reversed) {
      if (item.toStatus == 'cancelled' || item.toStatus == 'rejected') {
        return item;
      }
    }
    return null;
  }

  String _timelineTitle(BookingStatusHistory history) {
    final actorRole = history.changedByUser?.role?.toLowerCase();
    switch (history.toStatus) {
      case 'pending':
        if (history.fromStatus == null || history.fromStatus!.isEmpty) {
          return 'Booking dibuat';
        }
        return 'Booking menunggu konfirmasi';
      case 'accepted':
        return 'Booking diterima';
      case 'completed':
        return 'Booking selesai';
      case 'rejected':
        return 'Booking ditolak';
      case 'cancelled':
        return actorRole == 'provider'
            ? 'Booking ditolak'
            : 'Booking dibatalkan';
      default:
        return _statusLabel(history.toStatus);
    }
  }

  String? _historyActorLabel(BookingStatusHistory history) {
    final actor = history.changedByUser;
    if (actor == null) {
      return null;
    }
    final role = actor.role?.toLowerCase();
    final prefix = switch (role) {
      'provider' => 'Diubah oleh provider',
      'user' => 'Diubah oleh pemesan',
      'admin' => 'Diubah oleh admin',
      _ => 'Diubah oleh',
    };
    return '$prefix ${actor.displayName}';
  }

  String _counterpartName() {
    if (audience == BookingCardAudience.provider) {
      return booking.userName ?? booking.userEmail ?? 'Pemesan belum diketahui';
    }
    return booking.providerName ??
        booking.providerEmail ??
        'Provider belum diketahui';
  }

  String _counterpartLabel() {
    return audience == BookingCardAudience.provider ? 'Pemesan' : 'Provider';
  }

  String _initials(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return audience == BookingCardAudience.provider ? 'PM' : 'PR';
    }

    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final picked = parts.take(2).map((part) => part.substring(0, 1));
    final joined = picked.join().toUpperCase();
    return joined.isEmpty ? trimmed.substring(0, 1).toUpperCase() : joined;
  }

  String? _googleMapsUrl(Booking detailBooking) {
    final notes = detailBooking.requestNotes ?? '';
    final matched = RegExp(
      r'https://www\.google\.com/maps\?q=[^\s]+',
    ).firstMatch(notes);
    if (matched != null) {
      return matched.group(0);
    }
    if (detailBooking.locationLat == null ||
        detailBooking.locationLng == null) {
      return null;
    }
    return 'https://www.google.com/maps?q=${detailBooking.locationLat},${detailBooking.locationLng}';
  }

  Future<void> _openGoogleMaps(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }

    final counterpartName = _counterpartName();
    final counterpartLabel = _counterpartLabel();
    final rejectController = TextEditingController();
    var isRejecting = false;
    final canReject =
        audience == BookingCardAudience.provider &&
        booking.status == 'pending' &&
        onReject != null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) => DraggableScrollableSheet(
        initialChildSize: 0.68,
        minChildSize: 0.48,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> submitReject() async {
              final reason = rejectController.text.trim();
              if (reason.length < 15 || onReject == null) {
                return;
              }
              setSheetState(() => isRejecting = true);
              try {
                await onReject!(reason);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              } finally {
                if (dialogContext.mounted) {
                  setSheetState(() => isRejecting = false);
                }
              }
            }

            final rejectLength = rejectController.text.trim().length;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        FutureBuilder<BookingCardDetailData>(
                          future: onLoadDetail?.call(),
                          builder: (context, snapshot) {
                            final detailBooking =
                                snapshot.data?.booking ?? booking;
                            final histories =
                                snapshot.data?.histories ??
                                detailBooking.histories;
                            final terminalHistory = _latestTerminalHistory(
                              histories,
                            );
                            final resolvedStatusLabel = _sheetStatusLabel(
                              detailBooking.status,
                              terminalHistory: terminalHistory,
                            );
                            final resolvedStatusColor = _sheetStatusColor(
                              detailBooking.status,
                              terminalHistory: terminalHistory,
                            );
                            final cancellationTitle =
                                terminalHistory?.toStatus == 'rejected' ||
                                    (terminalHistory?.toStatus == 'cancelled' &&
                                        terminalHistory?.changedByUser?.role
                                                ?.toLowerCase() ==
                                            'provider')
                                ? 'Alasan penolakan'
                                : 'Alasan pembatalan';
                            final cancellationActorLabel =
                                terminalHistory != null
                                ? _historyActorLabel(terminalHistory)
                                : null;
                            final googleMapsUrl = _googleMapsUrl(detailBooking);

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            detailBooking.bookingCode.isEmpty
                                                ? 'Detail Booking'
                                                : detailBooking.bookingCode,
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w900,
                                                ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            detailBooking.serviceTypeName ??
                                                'Layanan',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    AppStatusPill(
                                      label: resolvedStatusLabel,
                                      color: resolvedStatusColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        resolvedStatusColor.withValues(
                                          alpha: 0.16,
                                        ),
                                        resolvedStatusColor.withValues(
                                          alpha: 0.06,
                                        ),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.88,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            _initials(counterpartName),
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  color: resolvedStatusColor,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              counterpartLabel,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              counterpartName,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _BottomSheetDetailGrid(
                                  children: [
                                    _BottomSheetInfoTile(
                                      icon: Icons.event_outlined,
                                      label: 'Tanggal',
                                      value: AppFormatters.toDisplayDateLong(
                                        detailBooking.bookingDate,
                                      ),
                                    ),
                                    _BottomSheetInfoTile(
                                      icon: Icons.schedule_outlined,
                                      label: 'Waktu',
                                      value: AppFormatters.toTimeRange(
                                        detailBooking.startTime,
                                        detailBooking.endTime,
                                      ),
                                    ),
                                    _BottomSheetInfoTile(
                                      icon: Icons.payments_outlined,
                                      label: 'Total',
                                      value: AppFormatters.toIdr(
                                        detailBooking.totalPrice,
                                      ),
                                    ),
                                    _BottomSheetInfoTile(
                                      icon: Icons.badge_outlined,
                                      label: 'Status',
                                      value: resolvedStatusLabel,
                                      valueColor: resolvedStatusColor,
                                    ),
                                  ],
                                ),
                                if ((detailBooking.requestNotes ?? '')
                                    .trim()
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  _BottomSheetNotePanel(
                                    title: 'Catatan booking',
                                    text: detailBooking.requestNotes!,
                                    icon: Icons.notes_rounded,
                                  ),
                                ],
                                if ((detailBooking.cancelReason ?? '')
                                    .trim()
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  _BottomSheetNotePanel(
                                    title: cancellationTitle,
                                    text: detailBooking.cancelReason!,
                                    subtitle: cancellationActorLabel,
                                    icon: Icons.info_outline_rounded,
                                    tone: const Color(0xFFFEF2F2),
                                    borderColor: const Color(0xFFFECACA),
                                  ),
                                ],
                                if (googleMapsUrl != null) ...[
                                  const SizedBox(height: 12),
                                  _BottomSheetNotePanel(
                                    title: 'Link Google Maps',
                                    icon: Icons.map_outlined,
                                    text: googleMapsUrl,
                                    textWidget: InkWell(
                                      onTap: () =>
                                          _openGoogleMaps(googleMapsUrl),
                                      child: Text(
                                        googleMapsUrl,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: AppTheme.info,
                                              decoration:
                                                  TextDecoration.underline,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting)
                                  const CenterLoading()
                                else if (histories.isNotEmpty)
                                  _BottomSheetTimeline(
                                    histories: histories,
                                    titleBuilder: _timelineTitle,
                                    actorBuilder: _historyActorLabel,
                                    colorBuilder: (history) =>
                                        _sheetStatusColor(
                                          history.toStatus,
                                          terminalHistory: history,
                                        ),
                                  ),
                              ],
                            );
                          },
                        ),
                        if (canReject) ...[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tolak booking',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: const Color(0xFF991B1B),
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Berikan alasan penolakan agar tercatat di riwayat booking.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: rejectController,
                                  maxLines: 4,
                                  onChanged: (_) => setSheetState(() {}),
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Contoh: Jadwal bentrok dengan booking lain yang sudah terkonfirmasi.',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        rejectLength < 15
                                            ? 'Minimal 15 karakter.'
                                            : 'Alasan sudah mencukupi.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: rejectLength < 15
                                                  ? const Color(0xFFB91C1C)
                                                  : AppTheme.brand,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      '$rejectLength karakter',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed: isRejecting || rejectLength < 15
                                      ? null
                                      : submitReject,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFB91C1C),
                                    side: const BorderSide(
                                      color: Color(0xFFFCA5A5),
                                    ),
                                  ),
                                  icon: const Icon(Icons.close_rounded),
                                  label: Text(
                                    isRejecting
                                        ? 'Memproses...'
                                        : 'Konfirmasi tolak',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        OutlinedButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final counterpartName = _counterpartName();
    final counterpartLabel = _counterpartLabel();
    final statusColor = _statusColor(booking.status);
    final statusLabel = _statusLabel(booking.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () => _handleTap(context),
        borderRadius: BorderRadius.circular(26),
        child: AppSectionCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          statusColor.withValues(alpha: 0.18),
                          statusColor.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        _initials(counterpartName),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: statusColor,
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
                          booking.bookingCode.isEmpty
                              ? 'Booking ${booking.id}'
                              : booking.bookingCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          counterpartLabel,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          counterpartName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AppStatusPill(label: statusLabel, color: statusColor),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.medical_services_outlined,
                      size: 18,
                      color: AppTheme.brandDeep,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        booking.serviceTypeName ?? 'Layanan',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _BookingInfoTile(
                        icon: Icons.schedule_outlined,
                        label: 'Jadwal',
                        value: AppFormatters.toScheduleLabel(
                          date: booking.bookingDate,
                          startTime: booking.startTime,
                          endTime: booking.endTime,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BookingInfoTile(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Total',
                        value: AppFormatters.toIdr(booking.totalPrice),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    onTap != null
                        ? Icons.arrow_outward_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: AppTheme.mutedInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      onTap != null
                          ? 'Ketuk kartu untuk melihat detail booking'
                          : 'Ketuk kartu untuk melihat detail singkat booking',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingInfoTile extends StatelessWidget {
  const _BookingInfoTile({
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
      height: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppTheme.brandDeep),
          const SizedBox(height: 10),
          Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _BottomSheetDetailGrid extends StatelessWidget {
  const _BottomSheetDetailGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: children
          .map(
            (child) => SizedBox(
              width: (MediaQuery.sizeOf(context).width - 52) / 2,
              child: child,
            ),
          )
          .toList(),
    );
  }
}

class _BottomSheetInfoTile extends StatelessWidget {
  const _BottomSheetInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Icon(icon, size: 16, color: AppTheme.brandDeep),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 6),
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

class _BottomSheetNotePanel extends StatelessWidget {
  const _BottomSheetNotePanel({
    required this.title,
    required this.text,
    required this.icon,
    this.textWidget,
    this.subtitle,
    this.tone = const Color(0xFFF8FAFC),
    this.borderColor = AppTheme.border,
  });

  final String title;
  final String text;
  final IconData icon;
  final Widget? textWidget;
  final String? subtitle;
  final Color tone;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.mutedInk),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                if ((subtitle ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedInk),
                  ),
                ],
                const SizedBox(height: 6),
                textWidget ??
                    Text(text, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomSheetTimeline extends StatelessWidget {
  const _BottomSheetTimeline({
    required this.histories,
    required this.titleBuilder,
    required this.actorBuilder,
    required this.colorBuilder,
  });

  final List<BookingStatusHistory> histories;
  final String Function(BookingStatusHistory history) titleBuilder;
  final String? Function(BookingStatusHistory history) actorBuilder;
  final Color Function(BookingStatusHistory history) colorBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Status booking',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        for (final item in histories) ...[
          _BottomSheetTimelineTile(
            title: titleBuilder(item),
            subtitle: AppFormatters.toTimelineLabel(item.changedAt),
            color: colorBuilder(item),
            notes: item.notes,
            actorLabel: actorBuilder(item),
          ),
          if (item != histories.last) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _BottomSheetTimelineTile extends StatelessWidget {
  const _BottomSheetTimelineTile({
    required this.title,
    required this.subtitle,
    required this.color,
    this.notes,
    this.actorLabel,
  });

  final String title;
  final String subtitle;
  final Color color;
  final String? notes;
  final String? actorLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Container(width: 2, height: 42, color: AppTheme.border),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                if ((notes ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(notes!, style: Theme.of(context).textTheme.bodySmall),
                ],
                if ((actorLabel ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    actorLabel!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedInk),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
