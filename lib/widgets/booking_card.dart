// Tujuan: Menampilkan kartu booking yang lebih rapi, proporsional, dengan mode tampilan user/provider dan akses detail cepat melalui klik atau bottom sheet.
// Caller: BookingListScreen dan ProviderDashboardScreen.
// Dependensi: Booking, AppFormatters, AppSectionCard, AppStatusPill, AppTheme.
// Main Functions: BookingCard.build.
// Side Effects: Menampilkan bottom sheet detail booking saat kartu diketuk tanpa handler navigasi eksternal, dan dapat memicu aksi reject provider.

import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'app_ui.dart';

enum BookingCardAudience { user, provider }

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
    this.onReject,
    this.audience = BookingCardAudience.user,
  });

  final Booking booking;
  final VoidCallback? onTap;
  final Future<void> Function(String reason)? onReject;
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

  void _handleTap(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }

    final statusColor = _statusColor(booking.status);
    final statusLabel = _statusLabel(booking.status);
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
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    booking.bookingCode.isEmpty
                                        ? 'Detail Booking'
                                        : booking.bookingCode,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    booking.serviceTypeName ?? 'Layanan',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            AppStatusPill(
                              label: statusLabel,
                              color: statusColor,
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
                                statusColor.withValues(alpha: 0.16),
                                statusColor.withValues(alpha: 0.06),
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
                                  color: Colors.white.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Center(
                                  child: Text(
                                    _initials(counterpartName),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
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
                                booking.bookingDate,
                              ),
                            ),
                            _BottomSheetInfoTile(
                              icon: Icons.schedule_outlined,
                              label: 'Waktu',
                              value: AppFormatters.toTimeRange(
                                booking.startTime,
                                booking.endTime,
                              ),
                            ),
                            _BottomSheetInfoTile(
                              icon: Icons.payments_outlined,
                              label: 'Total',
                              value: AppFormatters.toIdr(booking.totalPrice),
                            ),
                            _BottomSheetInfoTile(
                              icon: Icons.badge_outlined,
                              label: 'Status',
                              value: statusLabel,
                              valueColor: statusColor,
                            ),
                          ],
                        ),
                        if ((booking.requestNotes ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 18),
                          _BottomSheetNotePanel(
                            title: 'Catatan booking',
                            text: booking.requestNotes!,
                            icon: Icons.notes_rounded,
                          ),
                        ],
                        if ((booking.cancelReason ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _BottomSheetNotePanel(
                            title: 'Alasan pembatalan',
                            text: booking.cancelReason!,
                            icon: Icons.info_outline_rounded,
                            tone: const Color(0xFFFEF2F2),
                            borderColor: const Color(0xFFFECACA),
                          ),
                        ],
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
                        FilledButton(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppTheme.brandDeep),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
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
        crossAxisAlignment: CrossAxisAlignment.start,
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
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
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
    this.tone = const Color(0xFFF8FAFC),
    this.borderColor = AppTheme.border,
  });

  final String title;
  final String text;
  final IconData icon;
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
                const SizedBox(height: 6),
                Text(text, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
