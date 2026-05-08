// Tujuan: Mengelola spesialisasi provider dengan tampilan yang lebih modern, rapi, fokus pada layanan aktif, serta warna dan posisi aksi yang lebih konsisten di dalam shell tab profil provider.
// Caller: ProviderDashboardScreen pada tab Spesialisasi dan ProviderProfileScreen pada tab Spesialisasi.
// Dependensi: providerDashboardProvider, providerRepositoryProvider, ServiceType, EmptyState, AppSectionCard.
// Main Functions: SpecializationTab.build, _loadServiceTypes, _addSpecialization, _removeSpecialization.
// Side Effects: POST/DELETE /api/v1/providers/me/specializations, dengan intro section opsional dan kontrol form responsif agar tidak overflow di layar sempit serta tombol batal di kiri dan konfirmasi di kanan.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/certificate.dart';
import '../../../models/service_type.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/provider_dashboard_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/app_ui.dart';

class SpecializationTab extends ConsumerStatefulWidget {
  const SpecializationTab({super.key, this.sectionTitle, this.sectionSubtitle});

  final String? sectionTitle;
  final String? sectionSubtitle;

  @override
  ConsumerState<SpecializationTab> createState() => _SpecializationTabState();
}

class _SpecializationTabState extends ConsumerState<SpecializationTab> {
  String? _selectedServiceTypeId;
  bool _showAddForm = false;
  List<ServiceType> _serviceTypes = [];

  @override
  void initState() {
    super.initState();
    _loadServiceTypes();
  }

  Future<void> _loadServiceTypes() async {
    try {
      final repo = ref.read(providerRepositoryProvider);
      final services = await repo.getServiceTypes();
      setState(() => _serviceTypes = services);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading service types: $e')),
        );
      }
    }
  }

  Future<void> _addSpecialization() async {
    if (_selectedServiceTypeId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pilih tipe layanan')));
      return;
    }

    const snackBar = SnackBar(content: Text('Menambahkan spesialisasi...'));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(snackBar);

    final success = await ref
        .read(specializationManagementProvider.notifier)
        .addSpecialization(_selectedServiceTypeId!);

    if (mounted) {
      if (success) {
        setState(() {
          _selectedServiceTypeId = null;
          _showAddForm = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Spesialisasi berhasil ditambahkan')),
        );
      } else {
        final error = ref.read(specializationManagementProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error ?? 'Gagal menambahkan spesialisasi')),
        );
      }
    }
  }

  Future<void> _removeSpecialization(String specializationId) async {
    const snackBar = SnackBar(content: Text('Menghapus spesialisasi...'));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(snackBar);

    final success = await ref
        .read(specializationManagementProvider.notifier)
        .removeSpecialization(specializationId);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Spesialisasi berhasil dihapus')),
        );
      } else {
        final error = ref.read(specializationManagementProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error ?? 'Gagal menghapus spesialisasi')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final specializationsAsync = ref.watch(providerSpecializationsProvider);
    final managementState = ref.watch(specializationManagementProvider);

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
              const AppSectionHeader(
                title: 'Layanan yang Anda kuasai',
                subtitle:
                    'Pilih spesialisasi yang benar-benar ingin Anda tampilkan di profil.',
              ),
              const SizedBox(height: 16),
              _ResponsiveTwoUp(
                children: [
                  _SpecializationSummaryTile(
                    label: 'Spesialisasi aktif',
                    value: '${specializationsAsync.valueOrNull?.length ?? 0}',
                    icon: Icons.medical_services_outlined,
                    tone: AppTheme.brand,
                  ),
                  _SpecializationSummaryTile(
                    label: 'Pilihan layanan',
                    value: '${_serviceTypes.length}',
                    icon: Icons.category_outlined,
                    tone: AppTheme.info,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => setState(() => _showAddForm = !_showAddForm),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah spesialisasi'),
                ),
              ),
            ],
          ),
        ),
        if (_showAddForm) ...[
          const SizedBox(height: 16),
          AppSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tambah spesialisasi baru',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih layanan yang paling relevan dengan kompetensi Anda agar profil terasa fokus.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedServiceTypeId,
                  items: _serviceTypes
                      .map(
                        (e) => DropdownMenuItem<String>(
                          value: e.id.toString(),
                          child: Text(e.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedServiceTypeId = v),
                  decoration: const InputDecoration(labelText: 'Tipe layanan'),
                ),
                const SizedBox(height: 12),
                _ResponsiveTwoUp(
                  spacing: 8,
                  childHeight: 44,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _showAddForm = false),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Batal'),
                    ),
                    FilledButton.icon(
                      onPressed: managementState.isLoading
                          ? null
                          : _addSpecialization,
                      icon: managementState.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_task_outlined),
                      label: Text(
                        managementState.isLoading
                            ? 'Menambahkan...'
                            : 'Tambahkan',
                      ),
                    ),
                  ],
                ),
                if (managementState.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      managementState.error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Spesialisasi Aktif',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        const SizedBox(height: 8),
        // Specialization List
        specializationsAsync.when(
          data: (specializations) {
            if (specializations.isEmpty) {
              return const EmptyState(
                message:
                    'Belum ada spesialisasi. Tambahkan spesialisasi pertama Anda.',
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: specializations.length,
              itemBuilder: (context, index) {
                final spec = specializations[index];
                return SpecializationCard(
                  specialization: spec,
                  onRemove: () => _removeSpecialization(spec.id),
                );
              },
            );
          },
          error: (error, _) => EmptyState(message: error.toString()),
          loading: () => const CenterLoading(),
        ),
      ],
    );
  }
}

class SpecializationCard extends StatelessWidget {
  const SpecializationCard({
    super.key,
    required this.specialization,
    required this.onRemove,
  });

  final ProviderSpecialization specialization;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.brand.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              color: AppTheme.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  specialization.serviceTypeName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  specialization.serviceTypeCode,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFB91C1C),
            ),
            onPressed: onRemove,
          ),
        ],
      ),
    );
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
    final availableWidth = MediaQuery.sizeOf(context).width - 40;
    final tileWidth = _tileWidth(availableWidth);
    return SizedBox(
      width: tileWidth ?? availableWidth,
      height: childHeight,
      child: children.first,
    );
  }

  double? _tileWidth(double availableWidth) {
    final candidate = (availableWidth - spacing) / 2;
    if (candidate >= 116) {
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

class _SpecializationSummaryTile extends StatelessWidget {
  const _SpecializationSummaryTile({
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: tone),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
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
