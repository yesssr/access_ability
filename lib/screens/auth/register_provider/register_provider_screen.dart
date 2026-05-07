// Tujuan: Menjadi host flow registrasi provider 3 langkah dengan pengalaman yang lebih terarah, modern, konsisten dengan landing page mobile, dan penutup sukses yang jelas.
// Caller: GoRouter route /auth/register-provider.
// Dependensi: AuthProvider, ProviderRepository, AppPage/AppSectionCard, auth_ui, step widgets, media_picker, AppTheme.
// Main Functions: initState, _bootstrap, _onProvinceChanged, _pickProfileImage, _pickCertificate, _handlePrimaryAction, _buildStepIndicator, _buildStepSummaryCard, _buildStepBody, build.
// Side Effects: Membersihkan error auth lama saat screen dibuka, fetch master data lokasi/layanan, membuka kamera/galeri/file picker, upload multipart registrasi provider, dan mengarahkan user ke login setelah registrasi sukses.

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../models/location.dart';
import '../../../models/service_type.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/auth_ui.dart';
import '../../../widgets/app_ui.dart';
import '../../../utils/media_picker.dart';
import 'step_1_basic_location.dart';
import 'step_2_provider_info.dart';
import 'step_3_file_upload.dart';

class RegisterProviderScreen extends ConsumerStatefulWidget {
  const RegisterProviderScreen({super.key});

  @override
  ConsumerState<RegisterProviderScreen> createState() =>
      _RegisterProviderScreenState();
}

class _RegisterProviderScreenState
    extends ConsumerState<RegisterProviderScreen> {
  static const _stepLabels = ['Identitas', 'Layanan', 'Dokumen'];
  static const _stepTitles = [
    'Buat fondasi akun provider',
    'Jelaskan nilai layanan Anda',
    'Lengkapi dokumen verifikasi',
  ];
  static const _stepSubtitles = [
    'Isi identitas akun dan domisili utama agar profil Anda siap ditemukan user.',
    'Atur tarif, pengalaman, dan spesialisasi supaya user cepat memahami layanan Anda.',
    'Unggah foto profil dan sertifikat agar proses verifikasi berjalan lebih mulus.',
  ];

  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _baseLocationCityController = TextEditingController();
  final _pricePerHourController = TextEditingController();
  final _yearsExperienceController = TextEditingController();
  final _bioController = TextEditingController();

  int _step = 0;
  bool _initialLoading = true;
  bool _regencyLoading = false;
  bool _submitting = false;
  bool _registrationCompleted = false;
  double _uploadProgress = 0;
  String? _localError;

  List<LocationItem> _provinces = [];
  List<LocationItem> _regencies = [];
  List<ServiceType> _serviceTypes = [];

  String? _selectedProvinceId;
  String? _selectedProvinceName;
  String? _selectedRegencyId;
  String? _selectedRegencyName;
  final Set<int> _selectedServiceTypeIds = <int>{};

  File? _profileImage;
  File? _certificate;

  static const int _maxProfileImageBytes = 5 * 1024 * 1024;
  static const int _maxCertificateBytes = 10 * 1024 * 1024;

  String _friendlyError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final message = data['message']?.toString().trim();
        if (message != null && message.isNotEmpty) {
          return message;
        }

        final errors = data['errors'];
        if (errors is List && errors.isNotEmpty) {
          final lines = errors
              .whereType<Map<String, dynamic>>()
              .map((item) => item['message']?.toString().trim() ?? '')
              .where((item) => item.isNotEmpty)
              .toList();
          if (lines.isNotEmpty) {
            return lines.join('\n');
          }
        }
      }
      return 'Permintaan tidak dapat diproses. Periksa kembali data yang Anda isi.';
    }
    return error.toString();
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).clearErrors());
    Future.microtask(_bootstrap);
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _baseLocationCityController.dispose();
    _pricePerHourController.dispose();
    _yearsExperienceController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final repository = ref.read(providerRepositoryProvider);
      final result = await Future.wait([
        repository.getProvinces(),
        repository.getServiceTypes(),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _provinces = result[0] as List<LocationItem>;
        _serviceTypes = result[1] as List<ServiceType>;
        _initialLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = _friendlyError(error);
        _initialLoading = false;
      });
    }
  }

  Future<void> _onProvinceChanged(String? provinceId) async {
    ref.read(authProvider.notifier).clearErrors();
    setState(() {
      _localError = null;
      _selectedProvinceId = provinceId;
      _selectedProvinceName = _provinces
          .firstWhere(
            (item) => item.id == provinceId,
            orElse: () => const LocationItem(id: '', name: ''),
          )
          .name;
      _selectedRegencyId = null;
      _selectedRegencyName = null;
      _regencies = [];
      _regencyLoading = provinceId != null;
    });

    ref.read(authProvider.notifier).clearFieldError('province_id');
    ref.read(authProvider.notifier).clearFieldError('regency_id');

    if (provinceId == null || provinceId.isEmpty) {
      setState(() => _regencyLoading = false);
      return;
    }

    try {
      final regencies = await ref
          .read(providerRepositoryProvider)
          .getRegencies(provinceId);
      if (!mounted) {
        return;
      }
      setState(() {
        _regencies = regencies;
        _regencyLoading = false;
        _localError = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localError = _friendlyError(error);
        _regencyLoading = false;
      });
    }
  }

  Future<void> _pickProfileImage() async {
    ref.read(authProvider.notifier).clearErrors();
    setState(() => _localError = null);
    final imageFile = await AppMediaPicker.pickImageFile(
      context,
      title: 'Pilih foto profil',
    );
    if (imageFile == null) {
      return;
    }

    final size = await imageFile.length();
    if (size > _maxProfileImageBytes) {
      _showSnack('Foto profil maksimal 5MB');
      return;
    }

    final lowerName = imageFile.path.toLowerCase();
    if (!lowerName.endsWith('.jpg') &&
        !lowerName.endsWith('.jpeg') &&
        !lowerName.endsWith('.png')) {
      _showSnack('Foto profil harus JPG atau PNG');
      return;
    }

    setState(() => _profileImage = imageFile);
    ref.read(authProvider.notifier).clearFieldError('profile_image');
  }

  Future<void> _pickCertificate() async {
    ref.read(authProvider.notifier).clearErrors();
    setState(() => _localError = null);
    final file = await AppMediaPicker.pickDocumentOrImageFile(
      context,
      title: 'Pilih sertifikat pendukung',
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (file == null) {
      return;
    }

    final size = await file.length();
    if (size > _maxCertificateBytes) {
      _showSnack('Sertifikat maksimal 10MB');
      return;
    }

    final lowerName = file.path.toLowerCase();
    if (!lowerName.endsWith('.pdf') &&
        !lowerName.endsWith('.jpg') &&
        !lowerName.endsWith('.jpeg') &&
        !lowerName.endsWith('.png')) {
      _showSnack('Sertifikat harus PDF, JPG, atau PNG');
      return;
    }

    setState(() => _certificate = file);
    ref.read(authProvider.notifier).clearFieldError('provider_certificate');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handlePrimaryAction() async {
    if (_step == 0) {
      ref.read(authProvider.notifier).clearErrors();
      setState(() => _localError = null);
      if (_step1FormKey.currentState?.validate() ?? false) {
        setState(() => _step = 1);
      }
      return;
    }

    if (_step == 1) {
      ref.read(authProvider.notifier).clearErrors();
      setState(() => _localError = null);
      final stepValid = _step2FormKey.currentState?.validate() ?? false;
      if (stepValid && _selectedServiceTypeIds.isNotEmpty) {
        setState(() => _step = 2);
      } else if (stepValid) {
        _showSnack('Minimal pilih satu spesialisasi layanan');
      }
      return;
    }

    if (_profileImage == null || _certificate == null) {
      _showSnack('Foto profil dan sertifikat wajib diunggah');
      return;
    }
    if (_selectedServiceTypeIds.isEmpty) {
      _showSnack('Minimal pilih satu spesialisasi layanan');
      return;
    }
    if (_selectedProvinceId == null || _selectedRegencyId == null) {
      _showSnack('Provinsi dan kabupaten/kota wajib dipilih');
      return;
    }

    setState(() {
      _submitting = true;
      _uploadProgress = 0;
      _localError = null;
    });

    final ok = await ref
        .read(authProvider.notifier)
        .registerProvider(
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          phoneNumber: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          provinceId: _selectedProvinceId!,
          provinceName: _selectedProvinceName ?? '',
          regencyId: _selectedRegencyId!,
          regencyName: _selectedRegencyName ?? '',
          baseLocationCity: _baseLocationCityController.text.trim(),
          pricePerHour: num.tryParse(_pricePerHourController.text.trim()) ?? 0,
          yearsExperience: _yearsExperienceController.text.trim().isEmpty
              ? null
              : _yearsExperienceController.text.trim(),
          bio: _bioController.text.trim().isEmpty
              ? null
              : _bioController.text.trim(),
          providerSpecializationIds: _selectedServiceTypeIds.toList()..sort(),
          profileImage: _profileImage!,
          certificateFile: _certificate!,
          onSendProgress: (sent, total) {
            if (!mounted || total <= 0) {
              return;
            }
            setState(() => _uploadProgress = sent / total);
          },
        );

    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (ok) {
      setState(() {
        _registrationCompleted = true;
        _uploadProgress = 0;
      });
      return;
    }

    setState(() {
      _localError = ref.read(authProvider).error;
    });
  }

  Widget _buildStepIndicator() {
    return AppSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Langkah ${_step + 1} dari ${_stepLabels.length}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '${(((_step + 1) / _stepLabels.length) * 100).round()}%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.brandDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (_step + 1) / _stepLabels.length,
              minHeight: 8,
              backgroundColor: const Color(0xFFE5E7EB),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(_stepLabels.length, (index) {
              final active = index == _step;
              final completed = index < _step;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: completed || active
                          ? AppTheme.brand.withValues(
                              alpha: active ? 0.14 : 0.10,
                            )
                          : AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: completed || active
                            ? AppTheme.brand.withValues(alpha: 0.20)
                            : AppTheme.border,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: completed || active
                                ? AppTheme.brand
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: completed || active
                                  ? AppTheme.brand
                                  : AppTheme.border,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: completed || active
                                        ? Colors.white
                                        : AppTheme.mutedInk,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _stepLabels[index],
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontWeight: active
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: active ? AppTheme.brandDark : null,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStepSummaryCard() {
    final icon = switch (_step) {
      0 => Icons.badge_outlined,
      1 => Icons.workspace_premium_outlined,
      _ => Icons.verified_outlined,
    };

    return AppSectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppTheme.brandDark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _stepLabels[_step],
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.brandDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _stepTitles[_step],
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  _stepSubtitles[_step],
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody(String? Function(String fieldName) backendError) {
    void clearFieldError(String field) {
      ref.read(authProvider.notifier).clearFieldError(field);
      ref.read(authProvider.notifier).clearErrors();
      if (_localError != null) {
        setState(() => _localError = null);
      }
    }

    switch (_step) {
      case 0:
        return Form(
          key: _step1FormKey,
          child: Step1BasicLocation(
            fullNameController: _fullNameController,
            emailController: _emailController,
            passwordController: _passwordController,
            phoneController: _phoneController,
            baseLocationCityController: _baseLocationCityController,
            provinces: _provinces,
            regencies: _regencies,
            selectedProvinceId: _selectedProvinceId,
            selectedRegencyId: _selectedRegencyId,
            regencyLoading: _regencyLoading,
            onProvinceChanged: _onProvinceChanged,
            onRegencyChanged: (regencyId) {
              setState(() {
                _selectedRegencyId = regencyId;
                _selectedRegencyName = _regencies
                    .firstWhere(
                      (item) => item.id == regencyId,
                      orElse: () => const LocationItem(id: '', name: ''),
                    )
                    .name;
              });
            },
            backendError: backendError,
            onAnyChanged: clearFieldError,
          ),
        );
      case 1:
        return Form(
          key: _step2FormKey,
          child: Step2ProviderInfo(
            pricePerHourController: _pricePerHourController,
            yearsExperienceController: _yearsExperienceController,
            bioController: _bioController,
            serviceTypes: _serviceTypes,
            selectedServiceTypeIds: _selectedServiceTypeIds,
            onSelectionChanged: () => setState(() {}),
            backendError: backendError,
            onAnyChanged: clearFieldError,
          ),
        );
      default:
        return Step3FileUpload(
          profileImage: _profileImage,
          certificate: _certificate,
          onPickImage: _pickProfileImage,
          onPickCertificate: _pickCertificate,
          backendError: backendError,
          isUploading: _submitting,
          uploadProgress: _uploadProgress,
        );
    }
  }

  Widget _buildBottomBar() {
    final isLastStep = _step == _stepLabels.length - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        border: const Border(top: BorderSide(color: AppTheme.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.brand.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isLastStep
                        ? Icons.task_alt_outlined
                        : Icons.arrow_forward_rounded,
                    color: AppTheme.brandDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLastStep
                            ? 'Periksa dokumen sebelum mengirim'
                            : 'Lanjut saat semua data utama sudah siap',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isLastStep
                            ? 'Langkah terakhir ini akan mengirim profil provider Anda.'
                            : 'Anda bisa kembali ke langkah sebelumnya kapan saja.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () {
                            ref.read(authProvider.notifier).clearErrors();
                            setState(() {
                              _localError = null;
                              _step -= 1;
                            });
                          },
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Kembali'),
                  ),
                ),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _handlePrimaryAction,
                  icon: Icon(
                    _submitting
                        ? Icons.sync_rounded
                        : isLastStep
                        ? Icons.verified_outlined
                        : Icons.arrow_forward_rounded,
                  ),
                  label: Text(
                    _submitting
                        ? 'Memproses...'
                        : isLastStep
                        ? 'Daftarkan provider'
                        : 'Lanjutkan',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AuthActionHint(
            prompt: 'Sudah punya akun provider?',
            actionLabel: 'Masuk',
            onTap: () => context.push('/auth/login'),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        AppHeroPanel(
          badge: 'Registrasi Terkirim',
          title: 'Profil provider Anda sudah berhasil dikirim',
          subtitle:
              'Terima kasih, data Anda sudah masuk ke sistem dan sedang ditinjau. Silakan masuk ke akun setelah proses verifikasi admin berjalan.',
          trailing: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.verified_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
        const SizedBox(height: 20),
        AppSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionHeader(
                title: 'Apa yang terjadi selanjutnya?',
                subtitle:
                    'Kami tampilkan langkah lanjut yang paling jelas supaya Anda tidak merasa prosesnya berhenti tiba-tiba.',
              ),
              const SizedBox(height: 16),
              const AuthInfoStrip(
                icon: Icons.mark_email_read_outlined,
                title: 'Cek akun yang baru didaftarkan',
                subtitle:
                    'Gunakan email dan password yang baru saja Anda isi untuk masuk kembali ke aplikasi.',
                tone: AppTheme.brand,
              ),
              const SizedBox(height: 12),
              const AuthInfoStrip(
                icon: Icons.fact_check_outlined,
                title: 'Menunggu verifikasi admin',
                subtitle:
                    'Sertifikat, informasi layanan, dan kelengkapan profil Anda sedang diperiksa sebelum provider dapat tampil dan menerima approval.',
                tone: AppTheme.info,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.go('/auth/login'),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Masuk ke akun'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.home_outlined),
                  label: const Text('Kembali ke landing'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    String? backendError(String fieldName) => authState.fieldErrors[fieldName];

    if (_initialLoading) {
      return const AppPage(child: CenterLoading());
    }

    if (_localError != null && _provinces.isEmpty && _serviceTypes.isEmpty) {
      return AppPage(
        appBar: AppBar(title: const Text('Daftar Provider')),
        child: AppMessageState(
          title: 'Gagal memuat form',
          message: _localError!,
        ),
      );
    }

    if (_registrationCompleted) {
      return AppPage(
        appBar: AppBar(title: const Text('Registrasi Provider')),
        child: _buildCompletionView(),
      );
    }

    return AppPage(
      appBar: AppBar(title: const Text('Daftar Provider')),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                const AuthIntroPanel(
                  badge: 'Provider Baru',
                  title:
                      'Bangun profil profesional yang enak dibaca calon user.',
                  subtitle:
                      'Kami pecah proses daftar jadi tiga langkah agar isian tetap fokus, tidak terasa berat, dan mudah dicek ulang.',
                  items: [
                    AuthIntroItem(
                      icon: Icons.map_outlined,
                      label: 'Lengkapi domisili',
                    ),
                    AuthIntroItem(
                      icon: Icons.medical_services_outlined,
                      label: 'Atur layanan',
                    ),
                    AuthIntroItem(
                      icon: Icons.upload_file_outlined,
                      label: 'Unggah dokumen',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const AuthInfoStrip(
                  icon: Icons.verified_user_outlined,
                  title: 'Fokus ke hal yang perlu ditampilkan user',
                  subtitle:
                      'Nama, lokasi, harga, layanan, dan dokumen disusun berurutan agar profil provider terasa meyakinkan sejak awal.',
                  tone: AppTheme.brand,
                ),
                const SizedBox(height: 16),
                _buildStepIndicator(),
                const SizedBox(height: 16),
                _buildStepSummaryCard(),
                if (_uploadProgress > 0 && _submitting) ...[
                  const SizedBox(height: 14),
                  AppSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sedang mengunggah dokumen',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: _uploadProgress,
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Upload ${(100 * _uploadProgress).toStringAsFixed(0)}%',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
                if (_localError != null || authState.error != null) ...[
                  const SizedBox(height: 14),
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
                            _localError ?? authState.error ?? '',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: const Color(0xFFB91C1C),
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final offsetAnimation = Tween<Offset>(
                      begin: const Offset(0.04, 0),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: offsetAnimation,
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _buildStepBody(backendError),
                  ),
                ),
              ],
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }
}
