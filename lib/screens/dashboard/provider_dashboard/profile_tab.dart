// Tujuan: Menampilkan dan mengedit profil provider beserta jadwal ketersediaan dengan tampilan yang lebih modern, jelas, dan mudah dipindai.
// Caller: ProviderDashboardScreen pada tab Profil.
// Dependensi: provider_dashboard_provider, model ProviderProfile/ProviderAvailability, AppFormatters, EmptyState, AppTheme, AppSectionCard.
// Main Functions: ProfileTab.build, _saveProfile, _addAvailability, _toggleAvailability, _deleteAvailability.
// Side Effects: PUT /api/v1/providers/me/profile dan POST/PUT/DELETE /api/v1/providers/me/availabilities.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/provider.dart';
import '../../../providers/provider_dashboard_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/app_ui.dart';
import '../../../widgets/common_widgets.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key});

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  late final TextEditingController _bioController;
  late final TextEditingController _priceController;
  late final TextEditingController _yearsController;
  late final TextEditingController _cityController;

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

    final success = await ref
        .read(profileEditProvider.notifier)
        .updateProfile(
          bio: _bioController.text.trim(),
          pricePerHour: price,
          baseLocationCity: _cityController.text.trim(),
          yearsExperience: years,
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

        return ListView(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 20),
          children: [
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
                  Row(
                    children: [
                      Expanded(
                        child: _HighlightMetricTile(
                          label: 'Harga per jam',
                          value: AppFormatters.toIdr(profile.pricePerHour),
                          icon: Icons.payments_outlined,
                          tone: AppTheme.brand,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: AppSectionHeader(
                          title: 'Informasi layanan',
                          subtitle:
                              'Atur hal yang paling memengaruhi keputusan calon pengguna: kota layanan, harga, pengalaman, dan deskripsi profil.',
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (!_isEditMode)
                        FilledButton.tonalIcon(
                          onPressed: () => setState(() => _isEditMode = true),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit'),
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: () {
                            _loadProfileData(profile);
                            setState(() => _isEditMode = false);
                          },
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Batal'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isEditMode)
                    Column(
                      children: [
                        TextField(
                          controller: _cityController,
                          decoration: const InputDecoration(
                            labelText: 'Kota lokasi utama',
                            hintText: 'Contoh: Jakarta Selatan',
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
                    Row(
                      children: [
                        Expanded(
                          child: _HighlightMetricTile(
                            label: 'Kota layanan',
                            value: profile.baseLocationCity,
                            icon: Icons.location_city_outlined,
                            tone: AppTheme.brandDeep,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _HighlightMetricTile(
                            label: 'Harga per jam',
                            value: AppFormatters.toIdr(profile.pricePerHour),
                            icon: Icons.payments_outlined,
                            tone: AppTheme.brand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _HighlightMetricTile(
                            label: 'Pengalaman',
                            value: '${profile.yearsExperience ?? '-'} tahun',
                            icon: Icons.workspace_premium_outlined,
                            tone: AppTheme.info,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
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
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await _pickTime(_startTime);
                                  if (picked != null) {
                                    setState(() => _startTime = picked);
                                  }
                                },
                                icon: const Icon(Icons.schedule_outlined),
                                label: Text('Mulai $_startTime'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await _pickTime(_endTime);
                                  if (picked != null) {
                                    setState(() => _endTime = picked);
                                  }
                                },
                                icon: const Icon(Icons.schedule_rounded),
                                label: Text('Selesai $_endTime'),
                              ),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(height: 10),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onToggle,
                  icon: Icon(
                    isActive
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                  ),
                  label: Text(isActive ? 'Nonaktifkan' : 'Aktifkan'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB91C1C),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Hapus'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
