// Tujuan: Menampilkan profil user yang mengikuti konten website, termasuk hero profil, ringkasan booking yang lebih ringkas di mobile, edit akun, dan panel informasi akun/logout.
// Caller: GoRouter /profile.
// Dependensi: AuthProvider, booking_provider, AppBottomNavigation, AppPage/AppSectionCard, AppTheme, custom form fields, AppMediaPicker.
// Main Functions: UserProfileScreen.build, _pickProfileImage, _save.
// Side Effects: PATCH /api/v1/users/me, fetch booking summary, membuka kamera/galeri untuk foto profil, dan logout dari auth storage dengan kartu ringkasan user yang lebih rapat dan tidak menggandakan judul screen.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/media_picker.dart';
import '../../widgets/app_navigation.dart';
import '../../widgets/app_ui.dart';
import '../../widgets/custom_form_fields.dart';

class UserProfileScreen extends ConsumerStatefulWidget {
  const UserProfileScreen({super.key});

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  File? _profileImageFile;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    final file = await AppMediaPicker.pickImageFile(
      context,
      title: 'Pilih foto profil',
    );
    if (file == null) {
      return;
    }
    setState(() => _profileImageFile = file);
  }

  Future<void> _save() async {
    final ok = await ref
        .read(authProvider.notifier)
        .updateCurrentUser(
          fullName: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          profileImage: _profileImageFile,
        );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Profil berhasil disimpan'
              : ref.read(authProvider).error ?? 'Gagal menyimpan profil',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final bookingAsync = ref.watch(myBookingListProvider);
    final user = auth.user;

    if (_nameController.text.isEmpty && user != null) {
      _nameController.text = user.fullName;
      _phoneController.text = user.phoneNumber ?? '';
    }

    final profileImage = _profileImageFile != null
        ? FileImage(_profileImageFile!)
        : (user?.imageUrl?.isNotEmpty == true
                  ? NetworkImage(user!.imageUrl!)
                  : null)
              as ImageProvider<Object>?;

    final initials = (user?.fullName ?? 'User')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    return AppPage(
      appBar: AppBar(title: const Text('Profil Saya')),
      bottomNavigationBar: const AppBottomNavigation(
        role: AppNavRole.user,
        currentIndex: 3,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 860;
              final profileCard = AppSectionCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppTheme.brand, width: 4),
                            image: profileImage != null
                                ? DecorationImage(
                                    image: profileImage,
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: profileImage == null
                              ? Center(
                                  child: Text(
                                    initials.isEmpty ? 'U' : initials,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          color: AppTheme.brand,
                                          fontWeight: FontWeight.w900,
                                        ),
                                  ),
                                )
                              : null,
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: IconButton.filled(
                            onPressed: _pickProfileImage,
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'User',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? 'Belum ada email',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              user?.role == 'provider'
                                  ? 'Penyedia Layanan'
                                  : 'Pengguna',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppTheme.brandDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );

              final sideCards = bookingAsync.when(
                data: (bookings) {
                  final total = bookings.length;
                  final completed = bookings
                      .where((item) => item.status == 'completed')
                      .length;

                  final statsRow = Row(
                    children: [
                      Expanded(
                        child: _ProfileStatCard(
                          icon: Icons.event_available_rounded,
                          label: 'Total Booking',
                          value: '$total',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ProfileStatCard(
                          icon: Icons.verified_rounded,
                          label: 'Layanan Selesai',
                          value: '$completed',
                        ),
                      ),
                    ],
                  );

                  return statsRow;
                },
                error: (_, _) => const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
              );

              if (stacked) {
                return Column(
                  children: [
                    profileCard,
                    const SizedBox(height: 16),
                    sideCards,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: profileCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: sideCards),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 860;
              final accountForm = AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'Informasi akun',
                      subtitle:
                          'Kelola nama, email, telepon, dan data dasar akun Anda.',
                    ),
                    const SizedBox(height: 18),
                    LabeledTextField(
                      label: 'Nama lengkap',
                      controller: _nameController,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      initialValue: user?.email ?? '',
                      readOnly: true,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 14),
                    LabeledTextField(
                      label: 'Nomor telepon',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: auth.loading ? null : _save,
                      icon: Icon(
                        auth.loading ? Icons.sync_rounded : Icons.save_outlined,
                      ),
                      label: Text(
                        auth.loading ? 'Menyimpan...' : 'Simpan Perubahan',
                      ),
                    ),
                  ],
                ),
              );

              final infoCard = AppSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            color: AppTheme.brandDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Informasi Akun',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _AccountMetaRow(label: 'Status Akun', value: 'Aktif'),
                    const SizedBox(height: 12),
                    _AccountMetaRow(
                      label: 'Role',
                      value: (user?.role ?? 'user').toUpperCase(),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          await ref.read(authProvider.notifier).logout();
                          if (!context.mounted) {
                            return;
                          }
                          context.go('/auth/login');
                        },
                        icon: const Icon(Icons.logout_rounded),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFEE2E2),
                          foregroundColor: const Color(0xFFB91C1C),
                        ),
                        label: const Text('Keluar'),
                      ),
                    ),
                  ],
                ),
              );

              if (stacked) {
                return Column(
                  children: [accountForm, const SizedBox(height: 16), infoCard],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: accountForm),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: infoCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppTheme.brand, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountMetaRow extends StatelessWidget {
  const _AccountMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedInk),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppTheme.brandDark,
          ),
        ),
      ],
    );
  }
}
