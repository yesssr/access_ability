// Tujuan: Menampilkan daftar sertifikat provider dan upload dokumen dengan tampilan yang lebih modern, jelas, profesional, serta warna dan posisi aksi yang konsisten di dalam shell tab profil provider.
// Caller: ProviderDashboardScreen pada tab Sertifikat dan ProviderProfileScreen pada tab Sertifikat.
// Dependensi: ProviderCertificate, certificateUploadProvider, EmptyState, AppFormatters, AppTheme, AppSectionCard, AppMediaPicker.
// Main Functions: CertificateTab.build, _pickFile, _uploadCertificate, CertificateCard.build.
// Side Effects: Membuka kamera/galeri/file picker lalu POST/DELETE /api/v1/providers/me/certifications, dengan intro section opsional dan aksi responsif agar tidak overflow di layar sempit serta tombol negatif di kiri dan konfirmasi di kanan.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/certificate.dart';
import '../../../providers/provider_dashboard_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../utils/media_picker.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/app_ui.dart';

class CertificateTab extends ConsumerStatefulWidget {
  const CertificateTab({super.key, this.sectionTitle, this.sectionSubtitle});

  final String? sectionTitle;
  final String? sectionSubtitle;

  @override
  ConsumerState<CertificateTab> createState() => _CertificateTabState();
}

class _CertificateTabState extends ConsumerState<CertificateTab> {
  File? _selectedFile;
  late final TextEditingController _nameController;
  bool _showUploadForm = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final file = await AppMediaPicker.pickDocumentOrImageFile(
        context,
        title: 'Pilih sertifikat',
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (file == null) {
        return;
      }
      final sizeMB = file.lengthSync() / (1024 * 1024);
      if (sizeMB > 10) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ukuran file maksimal 10MB')),
          );
        }
        return;
      }

      setState(() {
        _selectedFile = file;
        if (_nameController.text.trim().isEmpty) {
          _nameController.text = file.path.split('/').last;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error memilih file: $e')));
      }
    }
  }

  Future<void> _uploadCertificate() async {
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih file sertifikat terlebih dahulu')),
      );
      return;
    }

    final derivedName = _nameController.text.trim().isEmpty
        ? _selectedFile!.path.split('/').last
        : _nameController.text.trim();

    final success = await ref
        .read(certificateUploadProvider.notifier)
        .uploadCertificate(_selectedFile!, name: derivedName);

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _selectedFile = null;
        _nameController.clear();
        _showUploadForm = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sertifikat berhasil diunggah')),
      );
    } else {
      final error = ref.read(certificateUploadProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal mengunggah sertifikat')),
      );
    }
  }

  Future<void> _deleteCertificate(String certificateId) async {
    final success = await ref
        .read(certificateUploadProvider.notifier)
        .deleteCertificate(certificateId);

    if (!mounted) {
      return;
    }

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sertifikat berhasil dihapus')),
      );
    } else {
      final error = ref.read(certificateUploadProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Gagal menghapus sertifikat')),
      );
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'approved':
      case 'verified':
        return 'Terverifikasi';
      case 'rejected':
        return 'Ditolak';
      default:
        return 'Menunggu Review';
    }
  }

  @override
  Widget build(BuildContext context) {
    final certificatesAsync = ref.watch(providerCertificatesProvider);
    final uploadState = ref.watch(certificateUploadProvider);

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
                title: 'Dokumen profesional',
                subtitle:
                    'Simpan sertifikat untuk memperkuat kredibilitas profil Anda.',
              ),
              const SizedBox(height: 16),
              _ResponsiveTwoUp(
                children: [
                  _CertificateHighlightTile(
                    label: 'Total dokumen',
                    value: '${certificatesAsync.valueOrNull?.length ?? 0}',
                    icon: Icons.folder_outlined,
                    tone: AppTheme.brand,
                  ),
                  _CertificateHighlightTile(
                    label: 'Form upload',
                    value: _showUploadForm ? 'Terbuka' : 'Tertutup',
                    icon: Icons.upload_file_outlined,
                    tone: AppTheme.info,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () =>
                      setState(() => _showUploadForm = !_showUploadForm),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    _showUploadForm ? 'Tutup form upload' : 'Unggah sertifikat',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showUploadForm) ...[
          const SizedBox(height: 16),
          AppSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unggah sertifikat baru',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Gunakan nama dokumen yang jelas agar sertifikat mudah dikenali saat direview.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama sertifikat',
                    hintText: 'Contoh: Sertifikat Terapi Okupasi',
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          _UploadHintChip(label: 'PDF / JPG / PNG'),
                          _UploadHintChip(label: 'Maksimal 10MB'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedFile != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.insert_drive_file_outlined,
                                color: AppTheme.brandDeep,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _selectedFile!.path.split('/').last,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    setState(() => _selectedFile = null),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: uploadState.isLoading ? null : _pickFile,
                            icon: const Icon(Icons.attach_file_rounded),
                            label: const Text('Pilih file sertifikat'),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (uploadState.isLoading || uploadState.uploadProgress > 0)
                  LinearProgressIndicator(
                    value: uploadState.uploadProgress > 0
                        ? uploadState.uploadProgress
                        : null,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(999),
                  ),
                const SizedBox(height: 14),
                _ResponsiveTwoUp(
                  spacing: 8,
                  childHeight: 44,
                  children: [
                    OutlinedButton.icon(
                      onPressed: uploadState.isLoading
                          ? null
                          : () => setState(() => _showUploadForm = false),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Batal'),
                    ),
                    FilledButton.icon(
                      onPressed: uploadState.isLoading
                          ? null
                          : _uploadCertificate,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        uploadState.isLoading
                            ? 'Mengunggah...'
                            : 'Unggah dokumen',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Daftar Sertifikat',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        const SizedBox(height: 8),
        certificatesAsync.when(
          data: (certificates) {
            if (certificates.isEmpty) {
              return const EmptyState(
                message:
                    'Belum ada sertifikat. Unggah sertifikat pertama Anda.',
              );
            }
            return Column(
              children: certificates
                  .map(
                    (cert) => CertificateCard(
                      certificate: cert,
                      statusLabel: _statusLabel(cert.verificationStatus),
                      onDelete: () => _deleteCertificate(cert.id),
                    ),
                  )
                  .toList(),
            );
          },
          error: (error, _) => EmptyState(message: error.toString()),
          loading: () => const CenterLoading(),
        ),
      ],
    );
  }
}

class CertificateCard extends StatelessWidget {
  const CertificateCard({
    super.key,
    required this.certificate,
    required this.statusLabel,
    required this.onDelete,
  });

  final ProviderCertificate certificate;
  final String statusLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = certificate.verificationStatus.toLowerCase();
    final statusColor =
        normalizedStatus == 'approved' || normalizedStatus == 'verified'
        ? AppTheme.brand
        : (normalizedStatus == 'rejected' ? Colors.red : Colors.orange);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
      ),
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
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.workspace_premium_outlined,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      certificate.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus sertifikat',
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFB91C1C),
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CertificateMetaTile(
                  label: 'Diunggah',
                  value: AppFormatters.toDateString(certificate.uploadedAt),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CertificateMetaTile(
                  label: 'Masa berlaku',
                  value: certificate.expiresAt != null
                      ? AppFormatters.toDateString(certificate.expiresAt!)
                      : 'Tidak dicantumkan',
                ),
              ),
            ],
          ),
          if (certificate.fileUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              certificate.fileUrl,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _CertificateHighlightTile extends StatelessWidget {
  const _CertificateHighlightTile({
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

class _UploadHintChip extends StatelessWidget {
  const _UploadHintChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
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

class _CertificateMetaTile extends StatelessWidget {
  const _CertificateMetaTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
