// Tujuan: Menyediakan form order booking yang mengikuti website, termasuk ringkasan provider, preset availability, lokasi booking berbasis peta OpenStreetMap, GPS lokasi saat ini, estimasi harga, CTA submit yang lebih tegas di mobile, dan transisi sukses yang tetap menjaga back stack user.
// Caller: GoRouter /booking/new.
// Dependensi: BookingRepository, providerDetailProvider, geolocator, LocationPickerMap, AppFormatters, AppPage/AppSectionCard/AppStatusPill/AppMessageState, AppTheme.
// Main Functions: _pickDate, _pickTime, _applyAvailability, _ensureLocationAccess, _useCurrentLocation, _setCoordinates, _submit, _buildProviderSummary, _buildBookingForm, build.
// Side Effects: Meminta izin lokasi perangkat, membuka pengaturan lokasi/aplikasi bila perlu, mengambil GPS saat ini, mengubah koordinat booking dari tap peta, create booking lalu transisi ke list booking dan detail booking, serta menampilkan feedback submit.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../models/provider.dart';
import '../../providers/app_providers.dart';
import '../../providers/provider_list_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/location_picker_map.dart';

class BookingOrderScreen extends ConsumerStatefulWidget {
  const BookingOrderScreen({super.key, this.providerId});

  final String? providerId;

  @override
  ConsumerState<BookingOrderScreen> createState() => _BookingOrderScreenState();
}

class _BookingOrderScreenState extends ConsumerState<BookingOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _providerIdController = TextEditingController();
  final _bookingDateController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _locationAddressController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _notesController = TextEditingController();

  bool _loading = false;
  bool _requestingLocation = false;
  int? _selectedServiceTypeId;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _providerIdController.text = widget.providerId ?? '';
  }

  @override
  void dispose() {
    _providerIdController.dispose();
    _bookingDateController.dispose();
    _startController.dispose();
    _endController.dispose();
    _locationAddressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime? _parseTime(String value) {
    final parts = value.split(':');
    if (parts.length < 2) {
      return null;
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    return DateTime(2026, 1, 1, hour, minute);
  }

  double get _durationHours {
    final start = _parseTime(_startController.text);
    final end = _parseTime(_endController.text);
    if (start == null || end == null || !end.isAfter(start)) {
      return 0;
    }
    return end.difference(start).inMinutes / 60;
  }

  String _dayLabel(int dayOfWeek) {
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

  String _nextDateForDay(int dayOfWeek) {
    final today = DateTime.now();
    final todayBackendDay = today.weekday % 7;
    var delta = (dayOfWeek - todayBackendDay) % 7;
    if (delta < 0) {
      delta += 7;
    }
    if (delta == 0) {
      delta = 7;
    }
    return AppFormatters.dateYmd(today.add(Duration(days: delta)));
  }

  double? _parseCoordinate(TextEditingController controller) {
    return double.tryParse(controller.text.trim());
  }

  void _setCoordinates(double latitude, double longitude) {
    _latController.text = latitude.toStringAsFixed(6);
    _lngController.text = longitude.toStringAsFixed(6);
    setState(() {
      _submitError = null;
    });
  }

  void _applyAvailability(ProviderAvailability availability) {
    _bookingDateController.text = _nextDateForDay(availability.dayOfWeek);
    _startController.text = availability.startTime.substring(0, 5);
    _endController.text = availability.endTime.substring(0, 5);
    setState(() {});
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _requestingLocation = true;
      _submitError = null;
    });

    try {
      await _ensureLocationAccess();

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) {
        return;
      }

      _setCoordinates(position.latitude, position.longitude);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi saat ini berhasil digunakan')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submitError = error.toString().replaceFirst('Exception: ', '').trim();
      });
    } finally {
      if (mounted) {
        setState(() => _requestingLocation = false);
      }
    }
  }

  Future<void> _ensureLocationAccess() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception(
        'Izin lokasi ditolak. Izinkan akses lokasi agar aplikasi bisa memakai GPS saat ini.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      final opened = await Geolocator.openAppSettings();
      throw Exception(
        opened
            ? 'Izin lokasi diblokir permanen. Pengaturan aplikasi sudah dibuka, aktifkan akses lokasi lalu coba lagi.'
            : 'Izin lokasi diblokir permanen. Buka pengaturan aplikasi lalu aktifkan akses lokasi.',
      );
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      final opened = await Geolocator.openLocationSettings();
      throw Exception(
        opened
            ? 'Layanan lokasi perangkat sedang nonaktif. Pengaturan lokasi sudah dibuka, aktifkan GPS lalu coba lagi.'
            : 'Layanan lokasi perangkat sedang nonaktif. Aktifkan GPS lalu coba lagi.',
      );
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      initialDate: now.add(const Duration(days: 1)),
    );
    if (picked == null) {
      return;
    }
    _bookingDateController.text = AppFormatters.dateYmd(picked);
    setState(() {});
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) {
      return;
    }
    controller.text =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {});
  }

  String _friendlyBookingErrorMessage(Object error) {
    final raw = error.toString();
    if (raw.contains('another booking')) {
      return 'Provider sudah punya booking di jam tersebut. Silakan pilih jadwal lain.';
    }
    if (raw.contains('not available')) {
      return 'Provider tidak tersedia pada jadwal yang dipilih. Silakan pilih jam lain.';
    }
    if (raw.contains('Invalid time range')) {
      return 'Jam booking tidak valid. Pastikan jam mulai dan selesai sudah benar.';
    }
    if (raw.contains('Only user can create booking')) {
      return 'Akun Anda tidak punya izin untuk membuat booking.';
    }
    return 'Booking gagal dibuat. Coba periksa jadwal dan data input Anda.';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_durationHours <= 0) {
      setState(() {
        _submitError = 'Jam selesai harus setelah jam mulai.';
      });
      return;
    }

    if (_selectedServiceTypeId == null) {
      setState(() {
        _submitError = 'Pilih kategori layanan terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _submitError = null;
    });

    try {
      final locationBlock = [
        if (_locationAddressController.text.trim().isNotEmpty)
          'Alamat lokasi: ${_locationAddressController.text.trim()}',
        'Koordinat lokasi: ${_latController.text.trim()}, ${_lngController.text.trim()}',
        'Google Maps: https://www.google.com/maps?q=${_latController.text.trim()},${_lngController.text.trim()}',
      ].join('\n');

      final combinedNotes = [
        locationBlock,
        if (_notesController.text.trim().isNotEmpty)
          _notesController.text.trim(),
      ].join('\n\n');

      final bookingId = await ref
          .read(bookingRepositoryProvider)
          .createBooking({
            'provider_profile_id': _providerIdController.text.trim(),
            'service_type_id': _selectedServiceTypeId,
            'booking_date': _bookingDateController.text.trim(),
            'start_time': _startController.text.trim(),
            'end_time': _endController.text.trim(),
            'location_lat': double.tryParse(_latController.text.trim()) ?? 0,
            'location_lng': double.tryParse(_lngController.text.trim()) ?? 0,
            'request_notes': combinedNotes.trim().isEmpty
                ? null
                : combinedNotes.trim(),
          });

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Booking berhasil dibuat')));
      final router = GoRouter.of(context);
      router.go('/bookings');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        router.push('/bookings/$bookingId');
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submitError = _friendlyBookingErrorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _buildProviderSummary(ProviderProfile provider) {
    final specialization = provider.specializations.isEmpty
        ? 'Pendamping Professional'
        : provider.specializations.first.name;
    final location =
        (provider.regencyName ?? '').isNotEmpty &&
            (provider.provinceName ?? '').isNotEmpty
        ? '${provider.regencyName}, ${provider.provinceName}'
        : provider.baseLocationCity;

    return AppSectionCard(
      padding: const EdgeInsets.all(20),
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
                    provider.profileImageUrl!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      provider.profileImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _ProviderFallback(name: provider.fullName),
                    ),
                  )
                : _ProviderFallback(name: provider.fullName),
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
              if ((provider.avgRating ?? 0) > 0)
                AppStatusPill(
                  label: '${provider.avgRating!.toStringAsFixed(1)} Rating',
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
            specialization,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.brand,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          _SummaryLine(icon: Icons.location_on_outlined, text: location),
          const SizedBox(height: 8),
          _SummaryLine(
            icon: Icons.workspace_premium_outlined,
            text: provider.yearsExperience != null
                ? 'Pengalaman ${provider.yearsExperience} Tahun'
                : 'Pengalaman belum ditampilkan',
          ),
          const SizedBox(height: 8),
          _SummaryLine(
            icon: Icons.payments_outlined,
            text: '${AppFormatters.toIdr(provider.pricePerHour)} / jam',
          ),
        ],
      ),
    );
  }

  Widget _buildBookingForm(ProviderProfile provider) {
    final activeAvailabilities = provider.availabilities
        .where((item) => item.isActive)
        .toList();
    final estimate = _durationHours * provider.pricePerHour;

    if (_selectedServiceTypeId == null && provider.specializations.isNotEmpty) {
      _selectedServiceTypeId = provider.specializations.first.id;
    }
    if (_bookingDateController.text.isEmpty &&
        activeAvailabilities.isNotEmpty) {
      _applyAvailability(activeAvailabilities.first);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionHeader(
                title: 'Order Booking',
                subtitle:
                    'Isi data booking, pilih jadwal, lalu submit untuk membuat pesanan.',
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<int>(
                initialValue: _selectedServiceTypeId,
                decoration: const InputDecoration(
                  labelText: 'Kategori layanan',
                ),
                items: provider.specializations
                    .map(
                      (item) => DropdownMenuItem<int>(
                        value: item.id,
                        child: Text(item.name),
                      ),
                    )
                    .toList(),
                validator: (value) =>
                    value == null ? 'Layanan wajib dipilih' : null,
                onChanged: (value) =>
                    setState(() => _selectedServiceTypeId = value),
              ),
            ],
          ),
        ),
        if (activeAvailabilities.isNotEmpty) ...[
          const SizedBox(height: 16),
          AppSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Jadwal tersedia',
                  subtitle:
                      'Gunakan preset jadwal provider untuk mempercepat pengisian booking.',
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: activeAvailabilities
                      .map(
                        (item) => ActionChip(
                          label: Text(
                            '${_dayLabel(item.dayOfWeek)} • ${item.startTime.substring(0, 5)}-${item.endTime.substring(0, 5)}',
                          ),
                          onPressed: () => _applyAvailability(item),
                        ),
                      )
                      .toList(),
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
                title: 'Jadwal layanan',
                subtitle:
                    'Pilih tanggal dan jam booking yang paling sesuai dengan kebutuhan Anda.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bookingDateController,
                readOnly: true,
                onTap: _pickDate,
                decoration: const InputDecoration(
                  labelText: 'Tanggal booking',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Tanggal booking wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startController,
                      readOnly: true,
                      onTap: () => _pickTime(_startController),
                      decoration: const InputDecoration(
                        labelText: 'Jam mulai',
                        prefixIcon: Icon(Icons.schedule),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Jam mulai wajib diisi'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _endController,
                      readOnly: true,
                      onTap: () => _pickTime(_endController),
                      decoration: const InputDecoration(
                        labelText: 'Jam selesai',
                        prefixIcon: Icon(Icons.schedule_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Jam selesai wajib diisi';
                        }
                        if (_durationHours <= 0) {
                          return 'Jam selesai harus setelah jam mulai';
                        }
                        return null;
                      },
                    ),
                  ),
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
                title: 'Estimasi biaya',
                subtitle:
                    'Biaya dihitung dari tarif per jam provider dan durasi layanan yang Anda pilih.',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.brand.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppTheme.brandDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estimasi biaya',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppFormatters.toIdr(estimate),
                            style: Theme.of(context).textTheme.titleLarge,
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
        const SizedBox(height: 16),
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionHeader(
                title: 'Lokasi booking',
                subtitle:
                    'Ketuk titik di peta atau gunakan GPS perangkat agar provider mudah menemukan lokasi layanan.',
              ),
              const SizedBox(height: 16),
              LocationPickerMap(
                latitude: _parseCoordinate(_latController),
                longitude: _parseCoordinate(_lngController),
                requestingLocation: _requestingLocation,
                onUseCurrentLocation: _useCurrentLocation,
                onLocationPicked: (point) =>
                    _setCoordinates(point.latitude, point.longitude),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _locationAddressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alamat lokasi',
                  prefixIcon: Icon(Icons.pin_drop_outlined),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Latitude wajib diisi'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lngController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        prefixIcon: Icon(Icons.explore_outlined),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Longitude wajib diisi'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Tip: pilih titik di peta atau gunakan lokasi saat ini agar koordinat booking lebih akurat.',
                style: Theme.of(context).textTheme.bodySmall,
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
                title: 'Catatan tambahan',
                subtitle:
                    'Jelaskan kebutuhan khusus, kondisi lokasi, atau hal penting lain untuk provider.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Catatan untuk provider',
                ),
              ),
            ],
          ),
        ),
        if (_submitError != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFB91C1C),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _submitError!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFB91C1C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _loading ? null : _submit,
            icon: Icon(
              _loading
                  ? Icons.sync_rounded
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(_loading ? 'Membuat booking...' : 'Konfirmasi booking'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final providerAsync =
        widget.providerId == null || widget.providerId!.isEmpty
        ? null
        : ref.watch(providerDetailProvider(widget.providerId!));

    return AppPage(
      appBar: AppBar(title: const Text('Pesan Layanan')),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            if (providerAsync != null)
              providerAsync.when(
                data: (provider) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProviderSummary(provider),
                      const SizedBox(height: 16),
                      _buildBookingForm(provider),
                    ],
                  );
                },
                error: (error, _) => AppMessageState(
                  title: 'Gagal memuat provider',
                  message: '$error',
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: CenterLoading(),
                ),
              )
            else
              AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'Provider belum dipilih',
                      subtitle:
                          'Masukkan provider profile ID jika Anda membuka form ini tanpa memilih provider dari halaman detail.',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _providerIdController,
                      decoration: const InputDecoration(
                        labelText: 'Provider Profile ID',
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Provider wajib diisi'
                          : null,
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

class _ProviderFallback extends StatelessWidget {
  const _ProviderFallback({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initials = trimmed.isEmpty
        ? 'P'
        : trimmed
              .split(RegExp(r'\s+'))
              .where((part) => part.isNotEmpty)
              .take(2)
              .map((part) => part[0])
              .join()
              .toUpperCase();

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
