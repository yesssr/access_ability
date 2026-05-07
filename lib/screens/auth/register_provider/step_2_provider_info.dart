// Tujuan: Menampilkan langkah profil layanan provider dengan highlight nilai jual, input layanan yang lebih terarah, dan pemilihan spesialisasi yang lebih mudah dipindai.
// Caller: RegisterProviderScreen.
// Dependensi: ServiceType, AppValidators, AppSectionCard/AppSectionHeader, AppTheme, TextInputFormatter Flutter.
// Main Functions: Step2ProviderInfo.build, _StepValueChip.build, _ServiceTypeCard.build, _FieldCaption.build, _BioPromptChip.build.
// Side Effects: Tidak ada; render input dan pemilihan spesialisasi layanan.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/service_type.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/validators.dart';
import '../../../widgets/app_ui.dart';

class Step2ProviderInfo extends StatelessWidget {
  const Step2ProviderInfo({
    super.key,
    required this.pricePerHourController,
    required this.yearsExperienceController,
    required this.bioController,
    required this.serviceTypes,
    required this.selectedServiceTypeIds,
    required this.onSelectionChanged,
    required this.backendError,
    required this.onAnyChanged,
  });

  final TextEditingController pricePerHourController;
  final TextEditingController yearsExperienceController;
  final TextEditingController bioController;
  final List<ServiceType> serviceTypes;
  final Set<int> selectedServiceTypeIds;
  final VoidCallback onSelectionChanged;
  final String? Function(String fieldName) backendError;
  final ValueChanged<String> onAnyChanged;

  @override
  Widget build(BuildContext context) {
    final availableWidth = MediaQuery.sizeOf(context).width - 60;
    final cardWidth = MediaQuery.sizeOf(context).width > 460
        ? 180.0
        : availableWidth / 2;

    return ListView(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const AppSectionCard(
          child: Column(
            children: [
              AppSectionHeader(
                title: 'Tunjukkan keunggulan layanan Anda',
                subtitle:
                    'Bagian ini membantu user memahami kisaran biaya, pengalaman, dan fokus layanan Anda sejak awal.',
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StepValueChip(
                      icon: Icons.payments_outlined,
                      label: 'Harga transparan',
                      description: 'Membantu user memperkirakan biaya layanan.',
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _StepValueChip(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Spesialisasi jelas',
                      description:
                          'Membuat profil Anda lebih relevan saat dicari.',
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
                title: 'Informasi layanan',
                subtitle:
                    'Sorot tarif, pengalaman, dan ringkasan pendek tentang cara Anda membantu user.',
              ),
              const SizedBox(height: 16),
              const _FieldCaption(
                icon: Icons.sell_outlined,
                title: 'Harga per jam',
                subtitle:
                    'Masukkan tarif utama yang paling mewakili layanan Anda.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: pricePerHourController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Harga per jam',
                  prefixText: 'Rp ',
                  helperText: 'Masukkan angka tanpa titik atau koma',
                ),
                onChanged: (_) => onAnyChanged('price_per_hour'),
                validator: (value) {
                  final required = AppValidators.requiredText(
                    value,
                    field: 'Harga per jam',
                  );
                  if (required != null) {
                    return required;
                  }
                  final parsed = num.tryParse(value!.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Harga per jam harus lebih dari 0';
                  }
                  final backend = backendError('price_per_hour');
                  if (backend != null) {
                    return backend;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.timeline_outlined,
                title: 'Tahun pengalaman',
                subtitle:
                    'Pengalaman memberi gambaran tingkat kesiapan dan profesionalitas Anda.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: yearsExperienceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Tahun pengalaman',
                  suffixText: 'tahun',
                ),
                onChanged: (_) => onAnyChanged('years_experience'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return backendError('years_experience');
                  }
                  final parsed = num.tryParse(value.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Tahun pengalaman tidak valid';
                  }
                  return backendError('years_experience');
                },
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.notes_outlined,
                title: 'Bio singkat',
                subtitle:
                    'Jelaskan gaya layanan, kekuatan utama, atau fokus pendampingan Anda.',
              ),
              const SizedBox(height: 10),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _BioPromptChip(label: 'Pendampingan lansia'),
                  _BioPromptChip(label: 'Terapi dasar harian'),
                  _BioPromptChip(label: 'Responsif dan sabar'),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: bioController,
                maxLines: 5,
                maxLength: 300,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Bio singkat',
                  helperText:
                      'Ceritakan kekuatan utama layanan Anda dalam beberapa kalimat.',
                ),
                onChanged: (_) => onAnyChanged('bio'),
                validator: (value) {
                  if (value != null && value.length > 300) {
                    return 'Bio maksimal 300 karakter';
                  }
                  return backendError('bio');
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSectionHeader(
                title: 'Spesialisasi layanan',
                subtitle:
                    'Pilih minimal satu agar profil Anda relevan saat dicari user.',
                action: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selectedServiceTypeIds.isEmpty
                        ? const Color(0xFFFEF2F2)
                        : AppTheme.brand.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    selectedServiceTypeIds.isEmpty
                        ? 'Belum dipilih'
                        : '${selectedServiceTypeIds.length} dipilih',
                    style: TextStyle(
                      color: selectedServiceTypeIds.isEmpty
                          ? const Color(0xFFB91C1C)
                          : AppTheme.brandDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (serviceTypes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Memuat spesialisasi layanan...'),
                ),
              if (serviceTypes.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: serviceTypes.map((serviceType) {
                    final isSelected = selectedServiceTypeIds.contains(
                      serviceType.id,
                    );
                    return SizedBox(
                      width: cardWidth,
                      child: _ServiceTypeCard(
                        label: serviceType.name,
                        code: serviceType.code,
                        selected: isSelected,
                        onTap: () {
                          if (isSelected) {
                            selectedServiceTypeIds.remove(serviceType.id);
                          } else {
                            selectedServiceTypeIds.add(serviceType.id);
                          }
                          onSelectionChanged();
                        },
                      ),
                    );
                  }).toList(),
                ),
              if (serviceTypes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    backendError('provider_specialization') ??
                        (selectedServiceTypeIds.isEmpty
                            ? 'Minimal pilih 1 spesialisasi'
                            : '${selectedServiceTypeIds.length} spesialisasi dipilih'),
                    style: TextStyle(
                      color: selectedServiceTypeIds.isEmpty
                          ? const Color(0xFFB91C1C)
                          : AppTheme.brandDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepValueChip extends StatelessWidget {
  const _StepValueChip({
    required this.icon,
    required this.label,
    required this.description,
  });

  final IconData icon;
  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAF7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.brandDark, size: 18),
          ),
          const SizedBox(height: 12),
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(description, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _FieldCaption extends StatelessWidget {
  const _FieldCaption({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppTheme.brand.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: AppTheme.brandDark),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _ServiceTypeCard extends StatelessWidget {
  const _ServiceTypeCard({
    required this.label,
    required this.code,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String code;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.brand.withValues(alpha: 0.1)
                : const Color(0xFFF8FAF7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppTheme.brand : AppTheme.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.brand : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? AppTheme.brand : AppTheme.border,
                      ),
                    ),
                    child: Icon(
                      selected ? Icons.check : Icons.add,
                      size: 16,
                      color: selected ? Colors.white : AppTheme.mutedInk,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    code,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: selected ? AppTheme.brandDark : AppTheme.mutedInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: selected ? AppTheme.brandDark : AppTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                selected
                    ? 'Dipilih untuk profil layanan Anda'
                    : 'Ketuk untuk menambahkan ke profil',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BioPromptChip extends StatelessWidget {
  const _BioPromptChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(label, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
