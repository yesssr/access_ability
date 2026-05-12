// Tujuan: Menampilkan detail booking fresh dengan konten yang lebih setara dengan website: ringkasan provider dengan foto, ringkasan pesanan, lokasi, status history yang jelas, review yang hanya bisa dibuat satu kali, dan pembatalan yang hanya muncul untuk status pending aktif.
// Caller: GoRouter /bookings/:id.
// Dependensi: BookingProvider, BookingRepository, AppFormatters, AppPage/AppSectionCard/AppStatusPill/AppMessageState, AppTheme, url_launcher.
// Main Functions: _submitReview, _cancelBooking, _openMaps, _statusPresentation, _timelineTitle, build.
// Side Effects: Fetch history booking, submit review satu kali ke backend, membatalkan booking ke backend, dan membuka Google Maps dengan timeline yang menampilkan alasan serta pelaku perubahan status.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/booking.dart';
import '../../providers/app_providers.dart';
import '../../providers/booking_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_ui.dart';

class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  final _commentController = TextEditingController();
  final _cancelReasonController = TextEditingController();
  int _rating = 5;
  bool _submitting = false;
  bool _cancelling = false;

  @override
  void dispose() {
    _commentController.dispose();
    _cancelReasonController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    setState(() => _submitting = true);
    try {
      await ref
          .read(bookingRepositoryProvider)
          .submitReview(
            bookingId: widget.bookingId,
            rating: _rating,
            comment: _commentController.text.trim().isEmpty
                ? null
                : _commentController.text.trim(),
          );
      ref.invalidate(bookingDetailProvider(widget.bookingId));
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Review berhasil dikirim')));
    } catch (e) {
      final raw = e.toString();
      if (raw.contains('409') || raw.toLowerCase().contains('already exists')) {
        ref.invalidate(bookingDetailProvider(widget.bookingId));
      }
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            raw.contains('409') || raw.toLowerCase().contains('already exists')
                ? 'Review untuk layanan ini sudah pernah dikirim dan tidak bisa diubah.'
                : 'Gagal kirim review: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _cancelBooking() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Batalkan Booking'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tulis alasan pembatalan agar status booking lebih jelas.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cancelReasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan pembatalan',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Tutup'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Batalkan Booking'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _cancelling = true);
    try {
      await ref
          .read(bookingRepositoryProvider)
          .cancelBooking(
            widget.bookingId,
            reason: _cancelReasonController.text.trim().isEmpty
                ? 'Dibatalkan user'
                : _cancelReasonController.text.trim(),
          );
      ref.invalidate(bookingDetailProvider(widget.bookingId));
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Booking dibatalkan')));
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal membatalkan booking: $e')));
    } finally {
      if (mounted) {
        setState(() => _cancelling = false);
      }
    }
  }

  Future<void> _openMaps(Booking booking) async {
    final mapUrl = _googleMapsUrl(booking);
    if (mapUrl == null) {
      return;
    }
    final url = Uri.parse(mapUrl);
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  String? _googleMapsUrl(Booking booking) {
    final notes = booking.requestNotes ?? '';
    final matched = RegExp(
      r'https://www\.google\.com/maps\?q=[^\s]+',
    ).firstMatch(notes);
    if (matched != null) {
      return matched.group(0);
    }
    if (booking.locationLat == null || booking.locationLng == null) {
      return null;
    }
    return 'https://www.google.com/maps?q=${booking.locationLat},${booking.locationLng}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return AppTheme.info;
      case 'completed':
        return AppTheme.brand;
      case 'cancelled':
        return AppTheme.mutedInk;
      case 'rejected':
        return const Color(0xFFDC2626);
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

  _StatusPresentation _statusPresentation(
    Booking booking,
    List<BookingStatusHistory> histories,
  ) {
    final terminalHistory = _latestTerminalHistory(booking, histories);
    if (terminalHistory?.toStatus == 'rejected') {
      return const _StatusPresentation(
        label: 'Ditolak',
        color: Color(0xFFDC2626),
      );
    }
    if (terminalHistory?.toStatus == 'cancelled') {
      final cancelledByProvider =
          terminalHistory?.changedByUser?.role?.toLowerCase() == 'provider';
      return _StatusPresentation(
        label: cancelledByProvider ? 'Ditolak' : 'Dibatalkan',
        color: cancelledByProvider
            ? const Color(0xFFDC2626)
            : AppTheme.mutedInk,
      );
    }
    if (booking.status == 'rejected') {
      return const _StatusPresentation(
        label: 'Ditolak',
        color: Color(0xFFDC2626),
      );
    }
    if (booking.status == 'cancelled' &&
        terminalHistory?.changedByUser?.role?.toLowerCase() == 'provider') {
      return const _StatusPresentation(
        label: 'Ditolak',
        color: Color(0xFFDC2626),
      );
    }
    return _StatusPresentation(
      label: _statusLabel(booking.status),
      color: _statusColor(booking.status),
    );
  }

  BookingStatusHistory? _latestTerminalHistory(
    Booking booking,
    List<BookingStatusHistory> histories,
  ) {
    for (final item in histories.reversed) {
      if (item.toStatus == 'cancelled' || item.toStatus == 'rejected') {
        return item;
      }
    }
    return null;
  }

  bool _canUserCancel(Booking booking, List<BookingStatusHistory> histories) {
    final terminalHistory = _latestTerminalHistory(booking, histories);
    return booking.status == 'pending' && terminalHistory == null;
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

  Color _timelineColor(BookingStatusHistory history) {
    if (history.toStatus == 'rejected' ||
        (history.toStatus == 'cancelled' &&
            history.changedByUser?.role?.toLowerCase() == 'provider')) {
      return const Color(0xFFDC2626);
    }
    return _statusColor(history.toStatus);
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

  String _providerName(Booking booking) {
    return booking.providerName ?? booking.providerEmail ?? 'Provider';
  }

  String _bookingCode(Booking booking) {
    return booking.bookingCode.isNotEmpty ? booking.bookingCode : booking.id;
  }

  String _durationLabel(Booking booking) {
    final start = DateTime.tryParse('2026-01-01 ${booking.startTime}');
    final end = DateTime.tryParse('2026-01-01 ${booking.endTime}');
    if (start == null || end == null || !end.isAfter(start)) {
      return '-';
    }
    final hours = end.difference(start).inMinutes / 60;
    return '${hours.toStringAsFixed(2)} jam';
  }

  @override
  Widget build(BuildContext context) {
    final bookingAsync = ref.watch(bookingDetailProvider(widget.bookingId));

    return AppPage(
      appBar: AppBar(title: const Text('Detail Booking')),
      child: bookingAsync.when(
        data: (booking) {
          final historyFuture = ref
              .read(bookingRepositoryProvider)
              .getBookingHistory(widget.bookingId);

          return FutureBuilder<List<BookingStatusHistory>>(
            future: historyFuture,
            builder: (context, historySnapshot) {
              final histories = historySnapshot.data ?? booking.histories;
              final statusPresentation = _statusPresentation(
                booking,
                histories,
              );
              final terminalHistory = _latestTerminalHistory(
                booking,
                histories,
              );
              final cancellationActorLabel = terminalHistory != null
                  ? _historyActorLabel(terminalHistory)
                  : null;
              final googleMapsUrl = _googleMapsUrl(booking);
              final cancellationTitle =
                  terminalHistory?.toStatus == 'rejected' ||
                      (terminalHistory?.toStatus == 'cancelled' &&
                          terminalHistory?.changedByUser?.role?.toLowerCase() ==
                              'provider')
                  ? 'Alasan penolakan'
                  : 'Alasan pembatalan';
              final canUserCancel = _canUserCancel(booking, histories);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppStatusPill(
                        label: statusPresentation.label,
                        color: statusPresentation.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 860;
                      if (stacked) {
                        return Column(
                          children: [
                            _ProviderSummaryCard(
                              providerName: _providerName(booking),
                              bookingCode: _bookingCode(booking),
                              providerImageUrl: booking.providerImageUrl,
                              locationLabel: 'Lokasi provider',
                              serviceLabel:
                                  booking.serviceTypeName ?? 'Layanan',
                            ),
                            const SizedBox(height: 16),
                            _BookingDetailBody(
                              booking: booking,
                              histories: histories,
                              loadingHistory:
                                  historySnapshot.connectionState ==
                                  ConnectionState.waiting,
                              timelineColor: _timelineColor,
                              timelineTitle: _timelineTitle,
                              historyActorLabel: _historyActorLabel,
                              durationLabel: _durationLabel(booking),
                              cancellationTitle: cancellationTitle,
                              cancellationActorLabel: cancellationActorLabel,
                              googleMapsUrl: googleMapsUrl,
                              canCancel: canUserCancel,
                              onCancel: _cancelling ? null : _cancelBooking,
                              onOpenMaps: googleMapsUrl != null
                                  ? () => _openMaps(booking)
                                  : null,
                              reviewSection: _buildReviewSection(booking),
                            ),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 4,
                            child: _ProviderSummaryCard(
                              providerName: _providerName(booking),
                              bookingCode: _bookingCode(booking),
                              providerImageUrl: booking.providerImageUrl,
                              locationLabel: 'Lokasi provider',
                              serviceLabel:
                                  booking.serviceTypeName ?? 'Layanan',
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 7,
                            child: _BookingDetailBody(
                              booking: booking,
                              histories: histories,
                              loadingHistory:
                                  historySnapshot.connectionState ==
                                  ConnectionState.waiting,
                              timelineColor: _timelineColor,
                              timelineTitle: _timelineTitle,
                              historyActorLabel: _historyActorLabel,
                              durationLabel: _durationLabel(booking),
                              cancellationTitle: cancellationTitle,
                              cancellationActorLabel: cancellationActorLabel,
                              googleMapsUrl: googleMapsUrl,
                              canCancel: canUserCancel,
                              onCancel: _cancelling ? null : _cancelBooking,
                              onOpenMaps: googleMapsUrl != null
                                  ? () => _openMaps(booking)
                                  : null,
                              reviewSection: _buildReviewSection(booking),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
        error: (error, _) => AppMessageState(
          title: 'Gagal memuat detail booking',
          message: '$error',
        ),
        loading: () => const CenterLoading(),
      ),
    );
  }

  Widget _buildReviewSection(Booking booking) {
    if (booking.review != null) {
      final review = booking.review!;
      return AppSectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSectionHeader(
              title: 'Rating & Review',
              subtitle:
                  'Ulasan untuk layanan ini sudah tersimpan dan tidak bisa diubah lagi.',
            ),
            const SizedBox(height: 16),
            Row(
              children: List.generate(5, (index) {
                final active = index < review.rating;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(
                    active ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: active ? AppTheme.accent : AppTheme.border,
                    size: 22,
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            Text(
              '${review.rating}/5',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            if ((review.comment ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              _NotePanel(
                title: 'Komentar Anda',
                text: review.comment!,
                icon: Icons.rate_review_outlined,
              ),
            ],
            if ((review.createdAt ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Dikirim pada ${AppFormatters.toTimelineLabel(review.createdAt!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      );
    }

    if (booking.status == 'completed') {
      return AppSectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSectionHeader(
              title: 'Rating & Review',
              subtitle:
                  'Bagikan pengalaman Anda setelah layanan selesai digunakan.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: List.generate(5, (index) {
                final value = index + 1;
                return ChoiceChip(
                  label: Text('$value'),
                  selected: _rating == value,
                  onSelected: (_) => setState(() => _rating = value),
                );
              }),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Komentar review'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submitReview,
                icon: Icon(
                  _submitting ? Icons.sync_rounded : Icons.star_outline_rounded,
                ),
                label: Text(_submitting ? 'Mengirim...' : 'Kirim Review'),
              ),
            ),
          ],
        ),
      );
    }

    if (booking.status == 'cancelled' || booking.status == 'rejected') {
      return const AppSectionCard(
        child: Text(
          'Rating tidak tersedia untuk booking yang dibatalkan atau ditolak.',
        ),
      );
    }

    return const AppSectionCard(
      child: Text('Rating akan tersedia setelah booking selesai.'),
    );
  }
}

class _ProviderSummaryCard extends StatelessWidget {
  const _ProviderSummaryCard({
    required this.providerName,
    required this.bookingCode,
    required this.providerImageUrl,
    required this.locationLabel,
    required this.serviceLabel,
  });

  final String providerName;
  final String bookingCode;
  final String? providerImageUrl;
  final String locationLabel;
  final String serviceLabel;

  @override
  Widget build(BuildContext context) {
    final initials = providerName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    return AppSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: AppTheme.surface,
            ),
            clipBehavior: Clip.antiAlias,
            child: providerImageUrl != null && providerImageUrl!.isNotEmpty
                ? Image.network(
                    providerImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.brandDark, AppTheme.brand],
                          ),
                        ),
                        child: Center(
                          child: Text(
                            initials.isEmpty ? 'PR' : initials,
                            style: Theme.of(context).textTheme.headlineLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      );
                    },
                  )
                : Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.brandDark, AppTheme.brand],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        initials.isEmpty ? 'PR' : initials,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 18),
          Text(
            bookingCode,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
              color: AppTheme.mutedInk,
            ),
          ),
          const SizedBox(height: 8),
          Text(providerName, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(locationLabel, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Text(
            serviceLabel,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.brand,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingDetailBody extends StatelessWidget {
  const _BookingDetailBody({
    required this.booking,
    required this.histories,
    required this.loadingHistory,
    required this.timelineColor,
    required this.timelineTitle,
    required this.historyActorLabel,
    required this.durationLabel,
    required this.cancellationTitle,
    required this.cancellationActorLabel,
    required this.googleMapsUrl,
    required this.canCancel,
    required this.onCancel,
    required this.onOpenMaps,
    required this.reviewSection,
  });

  final Booking booking;
  final List<BookingStatusHistory> histories;
  final bool loadingHistory;
  final Color Function(BookingStatusHistory history) timelineColor;
  final String Function(BookingStatusHistory history) timelineTitle;
  final String? Function(BookingStatusHistory history) historyActorLabel;
  final String durationLabel;
  final String cancellationTitle;
  final String? cancellationActorLabel;
  final String? googleMapsUrl;
  final bool canCancel;
  final VoidCallback? onCancel;
  final VoidCallback? onOpenMaps;
  final Widget reviewSection;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionHeader(
                title: 'Ringkasan Pesanan',
                subtitle:
                    'Ringkasan informasi pesanan, koordinat lokasi, dan total biaya.',
              ),
              const SizedBox(height: 16),
              _DetailGrid(
                children: [
                  _InfoChipTile(
                    icon: Icons.event_outlined,
                    label: 'Tanggal',
                    value: AppFormatters.toDisplayDateLong(booking.bookingDate),
                  ),
                  _InfoChipTile(
                    icon: Icons.access_time_outlined,
                    label: 'Waktu',
                    value: AppFormatters.toTimeRange(
                      booking.startTime,
                      booking.endTime,
                    ),
                  ),
                  _InfoChipTile(
                    icon: Icons.timelapse_outlined,
                    label: 'Durasi',
                    value: durationLabel,
                  ),
                  _InfoChipTile(
                    icon: Icons.payments_outlined,
                    label: 'Harga total',
                    value: AppFormatters.toIdr(booking.totalPrice),
                  ),
                  _InfoChipTile(
                    icon: Icons.sell_outlined,
                    label: 'Harga per jam',
                    value: durationLabel == '-' || booking.totalPrice <= 0
                        ? '-'
                        : AppFormatters.toIdr(
                            booking.totalPrice /
                                ((double.tryParse(
                                              durationLabel.replaceAll(
                                                ' jam',
                                                '',
                                              ),
                                            ) ??
                                            1) <=
                                        0
                                    ? 1
                                    : double.parse(
                                        durationLabel.replaceAll(' jam', ''),
                                      )),
                          ),
                  ),
                ],
              ),
              if ((booking.requestNotes ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                _NotePanel(
                  title: 'Catatan Booking',
                  text: booking.requestNotes!,
                  icon: Icons.notes_rounded,
                ),
              ],
            ],
          ),
        ),
        if ((booking.cancelReason ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          AppSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: cancellationTitle,
                  subtitle:
                      cancellationActorLabel ?? 'Tersimpan pada status booking',
                ),
                const SizedBox(height: 14),
                _NotePanel(
                  title: cancellationTitle,
                  text: booking.cancelReason!,
                  icon: Icons.info_outline_rounded,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionHeader(
                title: 'Lokasi Booking',
                subtitle:
                    'Koordinat lokasi yang tersimpan untuk mempermudah provider menuju titik layanan.',
              ),
              const SizedBox(height: 16),
              _DetailGrid(
                children: [
                  _InfoChipTile(
                    icon: Icons.place_outlined,
                    label: 'Latitude',
                    value: booking.locationLat?.toStringAsFixed(6) ?? '-',
                  ),
                  _InfoChipTile(
                    icon: Icons.explore_outlined,
                    label: 'Longitude',
                    value: booking.locationLng?.toStringAsFixed(6) ?? '-',
                  ),
                ],
              ),
              if (onOpenMaps != null && googleMapsUrl != null) ...[
                const SizedBox(height: 16),
                _ClickableLinkPanel(
                  title: 'Link Google Maps',
                  url: googleMapsUrl!,
                  onTap: onOpenMaps!,
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: onOpenMaps != null
                    ? FilledButton.tonalIcon(
                        onPressed: onOpenMaps,
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Buka Maps'),
                      )
                    : const Text('Belum ada koordinat lokasi.'),
              ),
            ],
          ),
        ),
        if (canCancel) ...[
          const SizedBox(height: 16),
          AppSectionCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batalkan Booking?',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Anda masih bisa membatalkan booking sampai provider menerima pesanan ini.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onCancel,
                  child: const Text('Batalkan Booking'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        reviewSection,
        const SizedBox(height: 16),
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionHeader(
                title: 'Status History',
                subtitle:
                    'Perubahan status booking dari awal sampai kondisi terakhir.',
              ),
              const SizedBox(height: 16),
              if (loadingHistory)
                const CenterLoading()
              else if (histories.isEmpty)
                const AppMessageState(
                  title: 'Belum ada riwayat status',
                  message:
                      'Timeline booking akan muncul setelah ada perubahan status.',
                  icon: Icons.timeline_outlined,
                )
              else
                for (final item in histories) ...[
                  _TimelineTile(
                    title: timelineTitle(item),
                    subtitle: AppFormatters.toTimelineLabel(item.changedAt),
                    color: timelineColor(item),
                    notes: item.notes,
                    actorLabel: historyActorLabel(item),
                  ),
                  if (item != histories.last) const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailGrid extends StatelessWidget {
  const _DetailGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns = constraints.maxWidth >= 280;
        final itemWidth = useTwoColumns
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: children
              .map((child) => SizedBox(width: itemWidth, child: child))
              .toList(),
        );
      },
    );
  }
}

class _InfoChipTile extends StatelessWidget {
  const _InfoChipTile({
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
          Icon(icon, size: 18, color: AppTheme.mutedInk),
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
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _NotePanel extends StatelessWidget {
  const _NotePanel({
    required this.title,
    required this.text,
    required this.icon,
  });

  final String title;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCFCE7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.brandDark, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(text, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClickableLinkPanel extends StatelessWidget {
  const _ClickableLinkPanel({
    required this.title,
    required this.url,
    required this.onTap,
  });

  final String title;
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final linkStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: AppTheme.info,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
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
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              text: url,
              style: linkStyle,
              recognizer: TapGestureRecognizer()..onTap = onTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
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
            Container(width: 2, height: 48, color: AppTheme.border),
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

class _StatusPresentation {
  const _StatusPresentation({required this.label, required this.color});

  final String label;
  final Color color;
}
