// Tujuan: Menyediakan formatter presentasional untuk mata uang, tanggal, jam, dan range jadwal agar data backend lebih mudah dipahami pengguna.
// Caller: booking screens, provider screens, dashboard widgets, dan form booking.
// Dependensi: package:intl untuk lokalisasi Indonesia.
// Main Functions: toIdr, dateYmd, dateReadable, toDateString, toDisplayDate, toDisplayTime, toScheduleLabel, toTimelineLabel.
// Side Effects: Tidak ada; transformasi string dan DateTime lokal.

import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _idr = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String toIdr(num value) => _idr.format(value);

  static String dateYmd(DateTime value) =>
      DateFormat('yyyy-MM-dd').format(value);

  static String dateReadable(DateTime value) =>
      DateFormat('EEEE, d MMM yyyy', 'id_ID').format(value);

  static String toDateString(DateTime value) =>
      DateFormat('d MMM yyyy', 'id_ID').format(value);

  static String toDisplayDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }
    return DateFormat('d MMM yyyy', 'id_ID').format(parsed.toLocal());
  }

  static String toDisplayDateLong(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(parsed.toLocal());
  }

  static String toDisplayTime(String raw) {
    final normalized = raw.trim();
    if (normalized.isEmpty) {
      return '-';
    }

    final timeMatch = RegExp(r'^(\d{2}):(\d{2})').firstMatch(normalized);
    if (timeMatch != null) {
      return '${timeMatch.group(1)}.${timeMatch.group(2)}';
    }

    final parsed = DateTime.tryParse(normalized);
    if (parsed != null) {
      return DateFormat('HH.mm', 'id_ID').format(parsed.toLocal());
    }

    return normalized;
  }

  static String toScheduleLabel({
    required String date,
    required String startTime,
    required String endTime,
  }) {
    return '${toDisplayDate(date)}\n${toDisplayTime(startTime)} - ${toDisplayTime(endTime)}';
  }

  static String toTimeRange(String startTime, String endTime) {
    return '${toDisplayTime(startTime)} - ${toDisplayTime(endTime)}';
  }

  static String toTimelineLabel(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }
    return DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(parsed.toLocal());
  }
}
