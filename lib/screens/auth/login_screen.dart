// Tujuan: Menangani login dengan tampilan yang lebih modern, fokus, konsisten dengan landing page mobile, lebih nyaman dipakai, dan mempertahankan CTA utama tetap full-width di layar mobile.
// Caller: GoRouter route /auth/login.
// Dependensi: AuthProvider, GoRouter, AppPage/AppSectionCard, auth_ui, AppTheme.
// Main Functions: initState, _submit, _loginWithGoogle, _validateEmail, _validatePassword, build.
// Side Effects: Membersihkan error auth lama saat screen dibuka, request login email/password atau Google Sign-In native mobile, lalu navigasi ke dashboard yang sesuai role saat login sukses.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_ui.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_form_fields.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).clearErrors());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final ok = await ref
        .read(authProvider.notifier)
        .login(_emailController.text.trim(), _passwordController.text);

    if (!mounted || !ok) {
      return;
    }

    context.go(_dashboardPathForRole(ref.read(authProvider).user?.role));
  }

  Future<void> _loginWithGoogle() async {
    final ok = await ref.read(authProvider.notifier).loginWithGoogleMobile();
    if (!mounted || !ok) {
      return;
    }
    context.go(_dashboardPathForRole(ref.read(authProvider).user?.role));
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final email = value.trim();
    if (!email.contains('@') || !email.contains('.')) {
      return 'Format email belum valid';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Password wajib diisi';
    }
    if ((value ?? '').length < 8) {
      return 'Password minimal 8 karakter';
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
            badge: 'Akun Anda',
            title:
                'Masuk dengan cepat dan lanjutkan aktivitas yang sudah berjalan.',
            subtitle:
                'Akses booking, dashboard kerja, dan profil akun dari satu alur yang terasa rapi sejak awal.',
            items: [
              AuthIntroItem(
                icon: Icons.book_online_rounded,
                label: 'Lanjutkan booking',
              ),
              AuthIntroItem(
                icon: Icons.dashboard_customize_outlined,
                label: 'Dashboard tetap terarah',
              ),
              AuthIntroItem(
                icon: Icons.lock_outline_rounded,
                label: 'Masuk lebih aman',
              ),
            ],
          ),
          const SizedBox(height: 20),
          const AuthInfoStrip(
            icon: Icons.login_rounded,
            title: 'Akses yang paling sering dipakai',
            subtitle:
                'Masuk dulu, lalu sistem akan langsung mengarahkan Anda ke area yang sesuai dengan role akun.',
            tone: AppTheme.info,
          ),
          const SizedBox(height: 14),
          AppSectionCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Masuk',
                    subtitle:
                        'Pilih cara masuk yang paling nyaman, lalu lanjutkan ke area kerja akun Anda.',
                  ),
                  const SizedBox(height: 18),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AuthFocusChip(
                        icon: Icons.flash_on_outlined,
                        label: 'Akses cepat',
                      ),
                      AuthFocusChip(
                        icon: Icons.lock_outline_rounded,
                        label: 'Data akun aman',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: authState.loading ? null : _loginWithGoogle,
                      icon: const Icon(Icons.language_rounded),
                      label: Text(
                        authState.loading
                            ? 'Memproses Google...'
                            : 'Lanjutkan dengan Google',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('atau'),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const AuthFormSection(
                    title: 'Email akun',
                    subtitle:
                        'Gunakan email yang sudah terdaftar di ACCESS-ABILITY.',
                  ),
                  const SizedBox(height: 14),
                  LabeledTextField(
                    label: 'Email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: _validateEmail,
                  ),
                  const SizedBox(height: 14),
                  AuthFormSection(
                    title: 'Password',
                    subtitle:
                        'Minimal 8 karakter. Anda bisa menampilkan password saat perlu mengecek isian.',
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
                    validator: _validatePassword,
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
                            : Icons.login_rounded,
                      ),
                      label: Text(authState.loading ? 'Memproses...' : 'Masuk'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AuthActionHint(
            prompt: 'Belum punya akun user?',
            actionLabel: 'Daftar',
            onTap: () => context.push('/auth/register'),
          ),
        ],
      ),
    );
  }
}
