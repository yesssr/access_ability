// Tujuan: Menampilkan langkah awal registrasi provider dengan hirarki visual yang lebih jelas, input lebih terarah, dan password yang lebih mudah dikontrol pengguna.
// Caller: RegisterProviderScreen.
// Dependensi: LocationItem, AppValidators, AppSectionCard/AppSectionHeader, AppTheme, TextInputFormatter Flutter.
// Main Functions: Step1BasicLocation.build, _Step1BasicLocationState.build, _StepFocusTile.build, _FieldCaption.build.
// Side Effects: Tidak ada; hanya validasi dan render input.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/location.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/validators.dart';
import '../../../widgets/app_ui.dart';

class Step1BasicLocation extends StatefulWidget {
  const Step1BasicLocation({
    super.key,
    required this.fullNameController,
    required this.emailController,
    required this.passwordController,
    required this.phoneController,
    required this.baseLocationCityController,
    required this.provinces,
    required this.regencies,
    required this.selectedProvinceId,
    required this.selectedRegencyId,
    required this.regencyLoading,
    required this.onProvinceChanged,
    required this.onRegencyChanged,
    required this.backendError,
    required this.onAnyChanged,
  });

  final TextEditingController fullNameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController phoneController;
  final TextEditingController baseLocationCityController;
  final List<LocationItem> provinces;
  final List<LocationItem> regencies;
  final String? selectedProvinceId;
  final String? selectedRegencyId;
  final bool regencyLoading;
  final ValueChanged<String?> onProvinceChanged;
  final ValueChanged<String?> onRegencyChanged;
  final String? Function(String fieldName) backendError;
  final ValueChanged<String> onAnyChanged;

  @override
  State<Step1BasicLocation> createState() => _Step1BasicLocationState();
}

class _Step1BasicLocationState extends State<Step1BasicLocation> {
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const AppSectionCard(
          child: Column(
            children: [
              AppSectionHeader(
                title: 'Bangun identitas profesional Anda',
                subtitle:
                    'Lengkapi data akun dan domisili layanan agar calon user langsung percaya pada profil Anda.',
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StepFocusTile(
                      icon: Icons.verified_user_outlined,
                      label: 'Akun aman',
                      description: 'Email dan password dipakai untuk masuk.',
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _StepFocusTile(
                      icon: Icons.location_on_outlined,
                      label: 'Domisili jelas',
                      description:
                          'Lokasi membantu user menemukan provider terdekat.',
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
                title: 'Data akun',
                subtitle:
                    'Informasi ini menjadi pintu masuk dan identitas utama akun provider.',
              ),
              const SizedBox(height: 16),
              const _FieldCaption(
                icon: Icons.badge_outlined,
                title: 'Nama lengkap',
                subtitle: 'Nama profesional yang akan tampil ke user.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: widget.fullNameController,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => widget.onAnyChanged('full_name'),
                validator: (value) {
                  final required = AppValidators.requiredText(
                    value,
                    field: 'Nama lengkap',
                  );
                  if (required != null) {
                    return required;
                  }
                  if ((value?.trim().length ?? 0) < 3) {
                    return 'Nama minimal 3 karakter';
                  }
                  final backend = widget.backendError('full_name');
                  if (backend != null) {
                    return backend;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.mail_outline,
                title: 'Email aktif',
                subtitle: 'Digunakan untuk login dan menerima informasi akun.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: widget.emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onChanged: (_) => widget.onAnyChanged('email'),
                validator: AppValidators.email,
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.lock_outline,
                title: 'Password',
                subtitle: 'Gunakan minimal 8 karakter agar akun tetap aman.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: widget.passwordController,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: 'Minimal 8 karakter',
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                onChanged: (_) => widget.onAnyChanged('password'),
                validator: AppValidators.password,
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.phone_outlined,
                title: 'Nomor telepon',
                subtitle: 'Akan dipakai untuk komunikasi terkait layanan.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: widget.phoneController,
                decoration: const InputDecoration(
                  labelText: 'Nomor telepon',
                  helperText: 'Opsional, hanya angka',
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => widget.onAnyChanged('phone_number'),
                validator: (_) => widget.backendError('phone_number'),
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
                title: 'Lokasi layanan',
                subtitle:
                    'Pilih wilayah utama Anda melayani agar jangkauan layanan terlihat jelas.',
              ),
              const SizedBox(height: 16),
              const _FieldCaption(
                icon: Icons.map_outlined,
                title: 'Provinsi',
                subtitle: 'Langkah awal untuk menentukan area operasional.',
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: widget.selectedProvinceId,
                decoration: const InputDecoration(labelText: 'Provinsi'),
                items: widget.provinces
                    .map(
                      (province) => DropdownMenuItem<String>(
                        value: province.id,
                        child: Text(province.name),
                      ),
                    )
                    .toList(),
                onChanged: widget.onProvinceChanged,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Provinsi wajib dipilih';
                  }
                  return widget.backendError('province_id');
                },
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.location_city_outlined,
                title: 'Kabupaten/Kota',
                subtitle:
                    'Daftar kota akan muncul setelah provinsi utama dipilih.',
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: widget.selectedRegencyId,
                decoration: const InputDecoration(labelText: 'Kabupaten/Kota'),
                items: widget.regencyLoading
                    ? const [
                        DropdownMenuItem<String>(
                          value: '',
                          child: Text('Memuat kabupaten/kota...'),
                        ),
                      ]
                    : widget.regencies
                          .map(
                            (regency) => DropdownMenuItem<String>(
                              value: regency.id,
                              child: Text(regency.name),
                            ),
                          )
                          .toList(),
                onChanged:
                    widget.regencyLoading || widget.selectedProvinceId == null
                    ? null
                    : widget.onRegencyChanged,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Kabupaten/kota wajib dipilih';
                  }
                  return widget.backendError('regency_id');
                },
              ),
              const SizedBox(height: 14),
              const _FieldCaption(
                icon: Icons.place_outlined,
                title: 'Detail alamat',
                subtitle:
                    'Tuliskan alamat atau penjelasan lokasi yang membantu user memahami area layanan Anda.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: widget.baseLocationCityController,
                decoration: const InputDecoration(
                  labelText: 'Detail alamat',
                  hintText: 'Contoh: Jl. Melati No. 12, dekat RSUD setempat',
                ),
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => widget.onAnyChanged('base_location_city'),
                validator: (value) {
                  final required = AppValidators.requiredText(
                    value,
                    field: 'Detail alamat',
                  );
                  if (required != null) {
                    return required;
                  }
                  return widget.backendError('base_location_city');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepFocusTile extends StatelessWidget {
  const _StepFocusTile({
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
