// Tujuan: Menampilkan dan mengedit profil provider beserta jadwal ketersediaan dengan tampilan yang lebih modern, jelas, dan mudah dipindai di dalam shell tab profil provider termasuk edit provinsi dan kabupaten/kota serta warna aksi yang lebih konsisten.
// Caller: ProviderDashboardScreen pada tab Profil dan ProviderProfileScreen pada tab Profil & Jadwal.
// Dependensi: provider_dashboard_provider, providerRepositoryProvider, model ProviderProfile/ProviderAvailability/LocationItem, AppFormatters, EmptyState, AppTheme, AppSectionCard.
// Main Functions: ProfileTab.build, _saveProfile, _bootstrapLocationOptions, _handleProvinceChanged, _addAvailability, _toggleAvailability, _deleteAvailability.
// Side Effects: GET lokasi provinsi/kabupaten dan PUT /api/v1/providers/me/profile serta POST/PUT/DELETE /api/v1/providers/me/availabilities, dengan intro section opsional, layout responsif, dan warna aksi warning/destructive yang lebih jelas di layar mobile sempit.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/location.dart';
import '../../../models/provider.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/provider_dashboard_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/app_ui.dart';
import '../../../widgets/common_widgets.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key, this.sectionTitle, this.sectionSubtitle});

  final String? sectionTitle;
  final String? sectionSubtitle;

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  late final TextEditingController _bioController;
  late final TextEditingController _priceController;
  late final TextEditingController _yearsController;
  late final TextEditingController _cityController;
  List<LocationItem> _provinces = const [];
  List<LocationItem> _regencies = const [];
  String? _selectedProvinceId;
  String? _selectedProvinceName;
  String? _selectedRegencyId;
  String? _selectedRegencyName;
  bool _didBootstrapLocations = false;
  bool _isLoadingRegencies = false;

  int _selectedDayOfWeek = 1;
  String _startTime = '09:00';
  String _endTime = '17:00';
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _bioController = TextEditingController();
    _priceController = TextEditingController();
    _yearsController = TextEditingController();
    _cityController = TextEditingController();
  }

  @override
  void dispose() {
    _bioController.dispose();
    _priceController.dispose();
    _yearsController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _loadProfileData(ProviderProfile profile) {
    _bioController.text = profile.bio ?? '';
    _priceController.text = profile.pricePerHour.toStringAsFixed(0);
    _yearsController.text = profile.yearsExperience?.toString() ?? '';
    _cityController.text = profile.baseLocationCity;
  }

  Future<void> _bootstrapLocationOptions(ProviderProfile profile) async {
    final repo = ref.read(providerRepositoryProvider);
    final provinces = await repo.getProvinces();
    if (!mounted) {
      return;
    }

    final matchedProvince = provinces
        .where(
          (item) =>
              item.id == profile.provinceId ||
              item.name.toLowerCase() ==
                  (profile.provinceName ?? '').toLowerCase(),
        )
        .cast<LocationItem?>()
        .firstWhere((_) => true, orElse: () => null);

    List<LocationItem> regencies = const [];
    String? selectedProvinceId = matchedProvince?.id ?? profile.provinceId;
    String? selectedProvinceName =
        matchedProvince?.name ?? profile.provinceName;
    String? selectedRegencyId = profile.regencyId;
    String? selectedRegencyName = profile.regencyName;

    if (selectedProvinceId != null && selectedProvinceId.isNotEmpty) {
      regencies = await repo.getRegencies(selectedProvinceId);
      if (!mounted) {
        return;
      }
      final matchedRegency = regencies
          .where(
            (item) =>
                item.id == profile.regencyId ||
                item.name.toLowerCase() ==
                    (profile.regencyName ?? '').toLowerCase(),
          )
          .cast<LocationItem?>()
          .firstWhere((_) => true, orElse: () => null);
      selectedRegencyId = matchedRegency?.id ?? profile.regencyId;
      selectedRegencyName = matchedRegency?.name ?? profile.regencyName;
    }

    setState(() {
      _provinces = provinces;
      _regencies = regencies;
      _selectedProvinceId = selectedProvinceId;
      _selectedProvinceName = selectedProvinceName;
      _selectedRegencyId = selectedRegencyId;
      _selectedRegencyName = selectedRegencyName;
      _didBootstrapLocations = true;
      _isLoadingRegencies = false;
    });
  }

  Future<void> _handleProvinceChanged(String? provinceId) async {
    if (provinceId == null || provinceId.isEmpty) {
      setState(() {
        _selectedProvinceId = null;
        _selectedProvinceName = null;
        _selectedRegencyId = null;
        _selectedRegencyName = null;
        _regencies = const [];
        _isLoadingRegencies = false;
      });
      return;
    }

    final matchedProvince = _provinces
        .where((item) => item.id == provinceId)
        .cast<LocationItem?>()
        .firstWhere((_) => true, orElse: () => null);

    setState(() {
      _selectedProvinceId = provinceId;
      _selectedProvinceName = matchedProvince?.name;
      _selectedRegencyId = null;
      _selectedRegencyName = null;
      _regencies = const [];
      _isLoadingRegencies = true;
    });

    try {
      final regencies = await ref
          .read(providerRepositoryProvider)
          .getRegencies(provinceId);
      if (!mounted) {
        return;
      }
      setState(() {
        _regencies = regencies;
        _isLoadingRegencies = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _regencies = const [];
        _isLoadingRegencies = false;
      });
    }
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

  Future<String?> _pickTime(String initialValue) async {
    final segments = initialValue.split(':');
    final initialTime = TimeOfDay(
      hour: int.tryParse(segments.first) ?? 9,
      minute: int.tryParse(segments.length > 1 ? segments[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked == null) {
      return null;
    }
    return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _saveProfile() async {
    final price = double.tryParse(_priceController.text);
    final years = int.tryParse(_yearsController.text);

    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harga per jam tidak valid')),
      );
      return;
    }

    if (_selectedProvinceId == null ||
        _selectedProvinceName == null ||
        _selectedRegencyId == null ||
        _selectedRegencyName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih provinsi dan kabupaten/kota terlebih dahulu'),
        ),
      );
      return;
    }

    final success = await ref
        .read(profileEditProvider.notifier)
        .updateProfile(
          bio: _bioController.text.trim(),
          pricePerHour: price,
          baseLocationCity: _cityController.text.trim(),
          yearsExperience: years,
          provinceId: _selectedProvinceId,
          provinceName: _selectedProvinceName,
          regencyId: _selectedRegencyId,
          regencyName: _selectedRegencyName,
        );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() => _isEditMode = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui')),
      );
    } else {
      final error = ref.read(profileEditProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal memperbarui profil')),
      );
    }
  }

  Future<void> _addAvailability() async {
    final success = await ref
        .read(availabilityManagementProvider.notifier)
        .createAvailability(
          dayOfWeek: _selectedDayOfWeek,
          startTime: _startTime,
          endTime: _endTime,
        );

    if (!mounted) {
      return;
    }

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jadwal berhasil ditambahkan')),
      );
    } else {
      final error = ref.read(availabilityManagementProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal menambahkan jadwal')),
      );
    }
  }

  Future<void> _toggleAvailability(ProviderAvailability availability) async {
    final success = await ref
        .read(availabilityManagementProvider.notifier)
        .updateAvailability(availability.id, isActive: !availability.isActive);

    if (!mounted) {
      return;
    }

    if (!success) {
      final error = ref.read(availabilityManagementProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal memperbarui jadwal')),
      );
    }
  }

  Future<void> _deleteAvailability(String availabilityId) async {
    final success = await ref
        .read(availabilityManagementProvider.notifier)
        .deleteAvailability(availabilityId);

    if (!mounted) {
      return;
    }

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Jadwal berhasil dihapus')));
    } else {
      final error = ref.read(availabilityManagementProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal menghapus jadwal')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProviderProfileProvider);
    final availabilityAsync = ref.watch(providerAvailabilitiesProvider);
    final editState = ref.watch(profileEditProvider);
    final availabilityState = ref.watch(availabilityManagementProvider);

    return profileAsync.when(
      data: (profile) {
        if (!_isEditMode && _bioController.text.isEmpty) {
          _loadProfileData(profile);
        }
        if (!_didBootstrapLocations) {
          _didBootstrapLocations = true;
          Future.microtask(() => _bootstrapLocationOptions(profile));
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            if (widget.sectionTitle != null) ...[
              AppSectionCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: AppSectionHeader(
                  title: widget.sectionTitle!,
                  subtitle: widget.sectionSubtitle ?? '',
                ),
              ),
              const SizedBox(height: 12),
            ],
            AppSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: AppTheme.brand.withValues(alpha: 0.12),
                        backgroundImage:
                            profile.profileImageUrl != null &&
                                profile.profileImageUrl!.isNotEmpty
                            ? NetworkImage(profile.profileImageUrl!)
                            : null,
                        child:
                            profile.profileImageUrl == null ||
                                profile.profileImageUrl!.isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 32,
                                color: AppTheme.brandDark,
                              )
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.fullName,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile.regencyName != null &&
                                      profile.provinceName != null
                                  ? '${profile.baseLocationCity}, ${profile.regencyName}, ${profile.provinceName}'
                                  : profile.baseLocationCity,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _SoftBadge(
                                  icon: Icons.verified_user_outlined,
                                  label: profile.isVerified
                                      ? 'Terverifikasi'
                                      : 'Menunggu Verifikasi',
                                  tone: profile.isVerified
                                      ? AppTheme.brand
                                      : AppTheme.accent,
                                ),
                                if (profile.avgRating != null)
                                  _SoftBadge(
                                    icon: Icons.star_rounded,
                                    label:
                                        '${profile.avgRating!.toStringAsFixed(1)} rating',
                                    tone: AppTheme.accent,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _ResponsiveHalfWidth(
                        child: _HighlightMetricTile(
                          label: 'Harga per jam',
                          value: AppFormatters.toIdr(profile.pricePerHour),
                          icon: Icons.payments_outlined,
                          tone: AppTheme.brand,
                        ),
                      ),
                      _ResponsiveHalfWidth(
                        child: _HighlightMetricTile(
                          label: 'Pengalaman',
                          value: profile.yearsExperience != null
                              ? '${profile.yearsExperience} tahun'
                              : 'Belum diisi',
                          icon: Icons.workspace_premium_outlined,
                          tone: AppTheme.info,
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
                    title: 'Informasi dasar',
                    subtitle:
                        'Data identitas dan kontak utama yang paling sering dilihat pengguna.',
                  ),
                  const SizedBox(height: 14),
                  _InfoPanel(
                    items: [
                      _InfoPanelItem(
                        icon: Icons.person_outline_rounded,
                        label: 'Nama lengkap',
                        value: profile.fullName,
                      ),
                      _InfoPanelItem(
                        icon: Icons.location_on_outlined,
                        label: 'Lokasi utama',
                        value:
                            profile.regencyName != null &&
                                profile.provinceName != null
                            ? '${profile.baseLocationCity}, ${profile.regencyName}, ${profile.provinceName}'
                            : profile.baseLocationCity,
                      ),
                      if (profile.email != null && profile.email!.isNotEmpty)
                        _InfoPanelItem(
                          icon: Icons.alternate_email_rounded,
                          label: 'Email',
                          value: profile.email!,
                        ),
                      if (profile.phoneNumber != null &&
                          profile.phoneNumber!.isNotEmpty)
                        _InfoPanelItem(
                          icon: Icons.call_outlined,
                          label: 'Telepon',
                          value: profile.phoneNumber!,
                        ),
                      if (profile.avgRating != null)
                        _InfoPanelItem(
                          icon: Icons.star_outline_rounded,
                          label: 'Rating',
                          value:
                              '${profile.avgRating!.toStringAsFixed(1)} dari ${profile.totalReviews ?? 0} ulasan',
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppSectionHeader(
                        title: 'Informasi layanan',
                        subtitle:
                            'Atur hal yang paling memengaruhi keputusan calon pengguna: kota layanan, harga, pengalaman, dan deskripsi profil.',
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: !_isEditMode
                            ? FilledButton.tonalIcon(
                                onPressed: () =>
                                    setState(() => _isEditMode = true),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit'),
                              )
                            : OutlinedButton.icon(
                                onPressed: () {
                                  _loadProfileData(profile);
                                  setState(() => _isEditMode = false);
                                },
                                icon: const Icon(Icons.close_rounded),
                                label: const Text('Batal'),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isEditMode)
                    Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selectedProvinceId,
                          items: _provinces
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text(item.name),
                                ),
                              )
                              .toList(),
                          onChanged: editState.isLoading
                              ? null
                              : (value) => _handleProvinceChanged(value),
                          decoration: const InputDecoration(
                            labelText: 'Provinsi',
                            hintText: 'Pilih provinsi',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedRegencyId,
                          items: _regencies
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text(item.name),
                                ),
                              )
                              .toList(),
                          onChanged: editState.isLoading || _isLoadingRegencies
                              ? null
                              : (value) {
                                  final matchedRegency = _regencies
                                      .where((item) => item.id == value)
                                      .cast<LocationItem?>()
                                      .firstWhere(
                                        (_) => true,
                                        orElse: () => null,
                                      );
                                  setState(() {
                                    _selectedRegencyId = value;
                                    _selectedRegencyName = matchedRegency?.name;
                                  });
                                },
                          decoration: InputDecoration(
                            labelText: 'Kabupaten/Kota',
                            hintText: _isLoadingRegencies
                                ? 'Memuat kabupaten/kota...'
                                : 'Pilih kabupaten/kota',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _cityController,
                          decoration: const InputDecoration(
                            labelText: 'Detail alamat',
                            hintText: 'Contoh: Jl. Mawar No. 8',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _priceController,
                          decoration: const InputDecoration(
                            labelText: 'Harga per jam',
                            hintText: '100000',
                            prefixText: 'Rp ',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _yearsController,
                          decoration: const InputDecoration(
                            labelText: 'Tahun pengalaman',
                            hintText: '5',
                            suffixText: 'tahun',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _bioController,
                          decoration: const InputDecoration(
                            labelText: 'Bio / deskripsi',
                            hintText:
                                'Jelaskan keahlian, gaya layanan, dan jenis kebutuhan yang paling sering Anda tangani.',
                          ),
                          maxLines: 5,
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: editState.isLoading
                                ? null
                                : _saveProfile,
                            icon: editState.isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(
                              editState.isLoading
                                  ? 'Menyimpan perubahan...'
                                  : 'Simpan perubahan',
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ResponsiveHalfWidth(
                          child: _HighlightMetricTile(
                            label: 'Kota layanan',
                            value: profile.baseLocationCity,
                            icon: Icons.location_city_outlined,
                            tone: AppTheme.brandDeep,
                          ),
                        ),
                        _ResponsiveHalfWidth(
                          child: _HighlightMetricTile(
                            label: 'Harga per jam',
                            value: AppFormatters.toIdr(profile.pricePerHour),
                            icon: Icons.payments_outlined,
                            tone: AppTheme.brand,
                          ),
                        ),
                        _ResponsiveHalfWidth(
                          child: _HighlightMetricTile(
                            label: 'Pengalaman',
                            value: '${profile.yearsExperience ?? '-'} tahun',
                            icon: Icons.workspace_premium_outlined,
                            tone: AppTheme.info,
                          ),
                        ),
                        _ResponsiveHalfWidth(
                          child: _HighlightMetricTile(
                            label: 'Status profil',
                            value: profile.isVerified
                                ? 'Siap tampil'
                                : 'Menunggu review',
                            icon: Icons.shield_outlined,
                            tone: profile.isVerified
                                ? AppTheme.brand
                                : AppTheme.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bio profesional',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            (profile.bio ?? '').trim().isEmpty
                                ? 'Tambahkan bio agar pengguna lebih cepat memahami keahlian dan gaya layanan Anda.'
                                : profile.bio!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (editState.error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      editState.error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Jadwal ketersediaan',
                    subtitle:
                        'Atur jam layanan aktif agar calon pengguna tahu kapan Anda siap menerima order.',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tambah slot jadwal',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Buat jadwal yang benar-benar ingin Anda buka untuk booking baru.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int>(
                          initialValue: _selectedDayOfWeek,
                          items: List.generate(
                            7,
                            (index) => DropdownMenuItem<int>(
                              value: index,
                              child: Text(_dayLabel(index)),
                            ),
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedDayOfWeek = value);
                            }
                          },
                          decoration: const InputDecoration(labelText: 'Hari'),
                        ),
                        const SizedBox(height: 12),
                        _ResponsiveTwoUp(
                          spacing: 8,
                          childHeight: 44,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await _pickTime(_startTime);
                                if (picked != null) {
                                  setState(() => _startTime = picked);
                                }
                              },
                              icon: const Icon(Icons.schedule_outlined),
                              label: Text('Mulai $_startTime'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await _pickTime(_endTime);
                                if (picked != null) {
                                  setState(() => _endTime = picked);
                                }
                              },
                              icon: const Icon(Icons.schedule_rounded),
                              label: Text('Selesai $_endTime'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _SoftBadge(
                              icon: Icons.today_outlined,
                              label: _dayLabel(_selectedDayOfWeek),
                              tone: AppTheme.brandDeep,
                            ),
                            _SoftBadge(
                              icon: Icons.access_time_rounded,
                              label: '$_startTime - $_endTime',
                              tone: AppTheme.info,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: availabilityState.isLoading
                                ? null
                                : _addAvailability,
                            icon: const Icon(Icons.add),
                            label: Text(
                              availabilityState.isLoading
                                  ? 'Menyimpan slot...'
                                  : 'Tambah jadwal',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (availabilityState.error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      availabilityState.error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 16),
                  availabilityAsync.when(
                    data: (items) {
                      if (items.isEmpty) {
                        return const EmptyState(
                          message: 'Belum ada jadwal ketersediaan.',
                        );
                      }
                      return Column(
                        children: items
                            .map(
                              (item) => _AvailabilityCard(
                                label:
                                    '${_dayLabel(item.dayOfWeek)} • ${AppFormatters.toTimeRange(item.startTime, item.endTime)}',
                                isActive: item.isActive,
                                onToggle: availabilityState.isLoading
                                    ? null
                                    : () => _toggleAvailability(item),
                                onDelete: availabilityState.isLoading
                                    ? null
                                    : () => _deleteAvailability(item.id),
                              ),
                            )
                            .toList(),
                      );
                    },
                    error: (error, _) => EmptyState(message: error.toString()),
                    loading: () => const CenterLoading(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
      error: (error, _) => EmptyState(message: error.toString()),
      loading: () => const CenterLoading(),
    );
  }
}

class _SoftBadge extends StatelessWidget {
  const _SoftBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tone),
          const SizedBox(width: 6),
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

class _ResponsiveHalfWidth extends StatelessWidget {
  const _ResponsiveHalfWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _ResponsiveTwoUp(children: [child]).buildSingle(context);
  }
}

class _ResponsiveTwoUp extends StatelessWidget {
  const _ResponsiveTwoUp({
    required this.children,
    this.spacing = 12,
    this.childHeight,
  });

  final List<Widget> children;
  final double spacing;
  final double? childHeight;

  Widget buildSingle(BuildContext context) {
    final widget = children.first;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 40;
        final tileWidth = _tileWidth(availableWidth);
        return SizedBox(
          width: tileWidth ?? availableWidth,
          height: childHeight,
          child: widget,
        );
      },
    );
  }

  double? _tileWidth(double availableWidth) {
    final candidate = (availableWidth - spacing) / 2;
    if (candidate >= 132) {
      return candidate;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 40;
        final tileWidth = _tileWidth(availableWidth);
        final fullWidth = tileWidth == null;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final child in children)
              SizedBox(
                width: fullWidth ? availableWidth : tileWidth,
                height: childHeight,
                child: child,
              ),
          ],
        );
      },
    );
  }
}

class _HighlightMetricTile extends StatelessWidget {
  const _HighlightMetricTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.items});

  final List<_InfoPanelItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in items) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Icon(item.icon, size: 18, color: AppTheme.brandDeep),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.value,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (item != items.last) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _InfoPanelItem {
  const _InfoPanelItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({
    required this.label,
    required this.isActive,
    this.onToggle,
    this.onDelete,
  });

  final String label;
  final bool isActive;
  final VoidCallback? onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              _SoftBadge(
                icon: isActive
                    ? Icons.toggle_on_rounded
                    : Icons.toggle_off_rounded,
                label: isActive ? 'Aktif' : 'Nonaktif',
                tone: isActive ? AppTheme.brand : AppTheme.mutedInk,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ResponsiveTwoUp(
            spacing: 10,
            childHeight: 44,
            children: [
              OutlinedButton.icon(
                onPressed: onToggle,
                style: OutlinedButton.styleFrom(
                  foregroundColor: isActive
                      ? const Color(0xFFD97706)
                      : AppTheme.brandDark,
                  side: BorderSide(
                    color: isActive
                        ? const Color(0xFFFCD34D)
                        : AppTheme.brand.withValues(alpha: 0.24),
                  ),
                ),
                icon: Icon(
                  isActive
                      ? Icons.pause_circle_outline
                      : Icons.play_circle_outline,
                ),
                label: Text(isActive ? 'Nonaktifkan' : 'Aktifkan'),
              ),
              OutlinedButton.icon(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB91C1C),
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Hapus'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
