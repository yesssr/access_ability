// Tujuan: Menampilkan landing screen sebelum login dengan visual yang lebih modern, menonjolkan manfaat inti, dan mengarahkan user ke jalur masuk yang paling relevan dengan CTA full-width yang lebih natural di mobile.
// Caller: GoRouter route /.
// Dependensi: GoRouter, AppPage, AppSectionCard, AppTheme.
// Main Functions: HomeScreen.build.
// Side Effects: Navigasi ke login, registrasi user, atau registrasi provider; CTA cari provider dari landing diarahkan ke login agar alur pra-auth tidak membingungkan.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppBar(
        title: const Text('ACCESS-ABILITY'),
        actions: [
          TextButton(
            onPressed: () => context.push('/auth/login'),
            child: const Text('Masuk'),
          ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          _LandingHero(
            onExplore: () => context.push('/auth/login'),
            onLogin: () => context.push('/auth/login'),
          ),
          const SizedBox(height: 20),
          const SizedBox(
            height: 156,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _SnapshotCard(
                    label: 'Pencarian tenang',
                    value: 'Provider, jadwal, dan harga lebih cepat dipahami',
                    icon: Icons.search_rounded,
                    tone: AppTheme.info,
                  ),
                  SizedBox(width: 12),
                  _SnapshotCard(
                    label: 'Booking jelas',
                    value: 'Jadwal dan biaya terlihat sejak awal',
                    icon: Icons.event_available_rounded,
                    tone: AppTheme.brand,
                  ),
                  SizedBox(width: 12),
                  _SnapshotCard(
                    label: 'Profil terpercaya',
                    value: 'Verifikasi, sertifikat, dan layanan tersusun rapi',
                    icon: Icons.verified_user_rounded,
                    tone: AppTheme.accent,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const AppSectionHeader(
            title: 'Mulai Dari Jalur yang Tepat',
            subtitle:
                'Pilih peran Anda dulu agar langkah berikutnya terasa sederhana.',
          ),
          const SizedBox(height: 12),
          _RoleActionCard(
            icon: Icons.person_search_rounded,
            title: 'Cari pendamping untuk kebutuhan Anda',
            subtitle:
                'Telusuri provider, lihat profil layanan, dan pilih jadwal yang paling cocok.',
            buttonLabel: 'Cari provider',
            tone: AppTheme.brand,
            onPressed: () => context.push('/auth/login'),
          ),
          const SizedBox(height: 12),
          _RoleActionCard(
            icon: Icons.login_rounded,
            title: 'Masuk ke akun yang sudah ada',
            subtitle:
                'Lanjutkan booking, cek status layanan, atau buka dashboard kerja Anda.',
            buttonLabel: 'Masuk sekarang',
            tone: AppTheme.info,
            onPressed: () => context.push('/auth/login'),
          ),
          const SizedBox(height: 12),
          _RoleActionCard(
            icon: Icons.health_and_safety_outlined,
            title: 'Daftar sebagai provider layanan',
            subtitle:
                'Bangun profil profesional, unggah sertifikat, dan kelola booking dari mobile.',
            buttonLabel: 'Daftar provider',
            tone: AppTheme.accent,
            onPressed: () => context.push('/auth/register-provider'),
          ),
          const SizedBox(height: 22),
          const AppSectionHeader(
            title: 'Kenapa Lebih Mudah Dipakai',
            subtitle:
                'Konten penting ditampilkan lebih dulu supaya user tidak perlu menebak langkah selanjutnya.',
          ),
          const SizedBox(height: 12),
          const _BenefitPanel(
            items: [
              _BenefitItemData(
                icon: Icons.filter_alt_outlined,
                title: 'Pencarian tidak melelahkan',
                message:
                    'Kota, layanan, dan harga ditampilkan dengan struktur yang cepat dipindai.',
              ),
              _BenefitItemData(
                icon: Icons.pending_actions_rounded,
                title: 'Status layanan gampang diikuti',
                message:
                    'User dan provider sama-sama bisa melihat alur booking tanpa kebingungan.',
              ),
              _BenefitItemData(
                icon: Icons.mobile_friendly_rounded,
                title: 'Benar-benar terasa mobile',
                message:
                    'Navigasi, tombol, dan detail aksi disusun agar nyaman dipakai berulang setiap hari.',
              ),
            ],
          ),
          const SizedBox(height: 22),
          AppSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSectionHeader(
                  title: 'Belum Punya Akun User?',
                  subtitle:
                      'Buat akun lebih dulu untuk mulai memesan layanan dan menyimpan riwayat booking Anda.',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => context.push('/auth/register'),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Daftar sebagai user'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LandingHero extends StatelessWidget {
  const _LandingHero({required this.onExplore, required this.onLogin});

  final VoidCallback onExplore;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 430,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              'https://images.pexels.com/photos/7089401/pexels-photo-7089401.jpeg?auto=compress&cs=tinysrgb&w=1200',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.brandDark,
                        AppTheme.brandDeep,
                        AppTheme.brand,
                      ],
                    ),
                  ),
                );
              },
            ),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.10),
                    Colors.black.withValues(alpha: 0.40),
                    Colors.black.withValues(alpha: 0.72),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Akses layanan yang lebih jelas',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Temukan pendamping yang tepat tanpa bikin user kewalahan.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Cari provider, pahami jadwal, dan lanjut ke booking dari pengalaman mobile yang lebih tenang, rapi, dan mudah diikuti.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.brandDark,
                          ),
                          onPressed: onExplore,
                          child: const Text('Cari provider'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          onPressed: onLogin,
                          child: const Text('Masuk ke akun'),
                        ),
                      ),
                    ],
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

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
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
      width: 216,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: tone),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              value,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleActionCard extends StatelessWidget {
  const _RoleActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.tone,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final Color tone;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: tone, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: tone.withValues(alpha: 0.12),
                foregroundColor: tone,
              ),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitItemData {
  const _BenefitItemData({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;
}

class _BenefitPanel extends StatelessWidget {
  const _BenefitPanel({required this.items});

  final List<_BenefitItemData> items;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _BenefitTile(item: items[index]),
            if (index != items.length - 1) const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({required this.item});

  final _BenefitItemData item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.brand.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(item.icon, color: AppTheme.brandDark, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(item.message, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
