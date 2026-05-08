// Tujuan: Menangani registrasi user dengan alur yang lebih modern, ringan, konsisten dengan landing page mobile, terasa lebih ramah dipakai, dan menjaga tombol aksi utama tetap penuh lebar di mobile.
// Caller: GoRouter route /auth/register.
// Dependensi: AuthProvider, GoRouter, AppPage/AppSectionCard, auth_ui, custom form fields, AppTheme.
// Main Functions: initState, _submit, _showCompletionLoading, _required, build.
// Side Effects: Membersihkan error auth lama saat screen dibuka, register user, membuka screen auth terkait dengan push, menampilkan transisi loading singkat, lalu navigasi ke dashboard sesuai role saat registrasi sukses.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_ui.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_form_fields.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).clearErrors());
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String _dashboardPathForRole(String? role) {
    switch (role) {
      case 'provider':
        return '/dashboard/provider';
      case 'admin':
        return '/dashboard/admin';
      default:
        return '/dashboard/user';
    }
  }

  Future<void> _showCompletionLoading() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Akun berhasil dibuat. Menyiapkan dashboard Anda...',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (!mounted) {
      return;
    }
    Navigator.of(context, rootNavigator: true).pop();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final ok = await ref
        .read(authProvider.notifier)
        .registerUser(
          fullName: _fullNameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          phoneNumber: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
        );

    if (!mounted || !ok) {
      return;
    }

    await _showCompletionLoading();
    if (!mounted) {
      return;
    }
    context.go(_dashboardPathForRole(ref.read(authProvider).user?.role));
  }

  String? _required(String? value, String label) {
    if ((value ?? '').trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return AppPage(
      appBar: AppBar(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const AuthIntroPanel(
            badge: 'Akun Baru',
            title:
                'Buat akun dan mulai mencari pendamping dengan lebih tenang.',
            subtitle:
                'Form ini disederhanakan ke data yang benar-benar dibutuhkan supaya proses daftar terasa ringan.',
            items: [
              AuthIntroItem(
                icon: Icons.person_search_rounded,
                label: 'Mulai cari provider',
              ),
              AuthIntroItem(
                icon: Icons.schedule_rounded,
                label: 'Pantau booking',
              ),
              AuthIntroItem(
                icon: Icons.account_circle_outlined,
                label: 'Kelola profil',
              ),
            ],
          ),
          const SizedBox(height: 20),
          const AuthInfoStrip(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Daftar untuk kebutuhan utama dulu',
            subtitle:
                'Semua data ini masih bisa Anda perbarui lagi nanti dari profil, jadi fokus saja ke langkah awal yang paling penting.',
            tone: AppTheme.brand,
          ),
          const SizedBox(height: 14),
          AppSectionCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Daftar sebagai User',
                    subtitle:
                        'Semua informasi ini bisa Anda kelola lagi nanti dari profil.',
                  ),
                  const SizedBox(height: 18),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AuthFocusChip(
                        icon: Icons.task_alt_outlined,
                        label: 'Form ringkas',
                      ),
                      AuthFocusChip(
                        icon: Icons.edit_outlined,
                        label: 'Bisa diubah nanti',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const AuthFormSection(
                    title: 'Nama lengkap',
                    subtitle:
                        'Nama ini akan dipakai sebagai identitas utama akun Anda.',
                  ),
                  const SizedBox(height: 14),
                  LabeledTextField(
                    label: 'Nama lengkap',
                    controller: _fullNameController,
                    validator: (value) {
                      final error = _required(value, 'Nama lengkap');
                      if (error != null) {
                        return error;
                      }
                      if ((value ?? '').trim().length < 3) {
                        return 'Nama minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  const AuthFormSection(
                    title: 'Email akun',
                    subtitle:
                        'Dipakai untuk masuk dan menerima informasi penting akun.',
                  ),
                  const SizedBox(height: 14),
                  LabeledTextField(
                    label: 'Email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      final error = _required(value, 'Email');
                      if (error != null) {
                        return error;
                      }
                      final email = (value ?? '').trim();
                      if (!email.contains('@') || !email.contains('.')) {
                        return 'Format email belum valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  const AuthFormSection(
                    title: 'Nomor telepon',
                    subtitle:
                        'Opsional, tetapi membantu komunikasi terkait booking.',
                  ),
                  const SizedBox(height: 14),
                  LabeledTextField(
                    label: 'Nomor telepon',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  const SizedBox(height: 14),
                  AuthFormSection(
                    title: 'Password',
                    subtitle:
                        'Gunakan kombinasi yang mudah Anda ingat dan tetap aman.',
                    action: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  LabeledTextField(
                    label: 'Password',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    validator: (value) {
                      final error = _required(value, 'Password');
                      if (error != null) {
                        return error;
                      }
                      if ((value ?? '').length < 8) {
                        return 'Password minimal 8 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  AuthFormSection(
                    title: 'Konfirmasi password',
                    subtitle:
                        'Pastikan password yang Anda masukkan sama persis.',
                    action: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  LabeledTextField(
                    label: 'Konfirmasi password',
                    controller: _confirmController,
                    obscureText: _obscureConfirmPassword,
                    validator: (value) {
                      final error = _required(value, 'Konfirmasi password');
                      if (error != null) {
                        return error;
                      }
                      if (value != _passwordController.text) {
                        return 'Password belum sama';
                      }
                      return null;
                    },
                  ),
                  if (authState.error != null) ...[
                    const SizedBox(height: 12),
                    AuthErrorPanel(message: authState.error!),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: authState.loading ? null : _submit,
                      icon: Icon(
                        authState.loading
                            ? Icons.sync_rounded
                            : Icons.person_add_alt_1_rounded,
                      ),
                      label: Text(
                        authState.loading ? 'Memproses...' : 'Buat akun',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AuthActionHint(
            prompt: 'Sudah punya akun?',
            actionLabel: 'Masuk',
            onTap: () => context.push('/auth/login'),
          ),
        ],
      ),
    );
  }
}
