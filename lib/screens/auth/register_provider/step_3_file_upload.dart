// Tujuan: Menampilkan langkah upload file registrasi provider dengan kartu upload yang lebih jelas, modern, status kelengkapan yang lebih mudah dipahami, dan tombol picker dokumen yang penuh lebar di mobile.
// Caller: RegisterProviderScreen.
// Dependensi: dart:io File, AppSectionCard/AppSectionHeader, AppTheme.
// Main Functions: Step3FileUpload.build, _UploadCard.build, _RequirementItem.build, _formatFileSize.
// Side Effects: Tidak ada; render picker state dan progress upload.

import 'dart:io';

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/app_ui.dart';

class Step3FileUpload extends StatelessWidget {
  const Step3FileUpload({
    super.key,
    required this.profileImage,
    required this.certificate,
    required this.onPickImage,
    required this.onPickCertificate,
    this.uploadProgress = 0,
    this.isUploading = false,
    required this.backendError,
  });

  final File? profileImage;
  final File? certificate;
  final Future<void> Function() onPickImage;
  final Future<void> Function() onPickCertificate;
  final double uploadProgress;
  final bool isUploading;
  final String? Function(String fieldName) backendError;

  @override
  Widget build(BuildContext context) {
    final uploadedCount =
        (profileImage != null ? 1 : 0) + (certificate != null ? 1 : 0);
    final uploadStatus = uploadedCount == 2
        ? 'Lengkap'
        : uploadedCount == 1
        ? 'Hampir siap'
        : 'Siap upload';

    return ListView(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        AppSectionCard(
          child: Column(
            children: [
              const AppSectionHeader(
                title: 'Siapkan dokumen pendukung',
                subtitle:
                    'Dokumen yang jelas membantu proses verifikasi berjalan lebih cepat dan membuat profil Anda tampak lebih meyakinkan.',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppMetricTile(
                      label: 'Kelengkapan',
                      value: '$uploadedCount/2',
                      icon: Icons.folder_open_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppMetricTile(
                      label: 'Status',
                      value: uploadStatus,
                      icon: Icons.cloud_upload_outlined,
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
              _UploadCard(
                icon: Icons.account_circle_outlined,
                title: 'Foto profil',
                subtitle:
                    'Tampilkan foto yang jelas agar profil Anda mudah dikenali user.',
                statusLabel: profileImage == null ? 'Belum dipilih' : 'Siap',
                statusColor: profileImage == null
                    ? const Color(0xFFD97706)
                    : AppTheme.brandDark,
                buttonLabel: profileImage == null
                    ? 'Pilih foto profil'
                    : 'Ganti foto profil',
                fileName: profileImage?.path.split('/').last,
                fileDetail: profileImage == null
                    ? null
                    : _formatFileSize(profileImage!.lengthSync()),
                onPressed: onPickImage,
                helper: const [
                  _RequirementItem(label: 'Format JPG atau PNG'),
                  _RequirementItem(label: 'Ukuran maksimal 5MB'),
                ],
                errorText: backendError('profile_image'),
              ),
              const SizedBox(height: 18),
              _UploadCard(
                icon: Icons.file_present_outlined,
                title: 'Sertifikat pendukung',
                subtitle:
                    'Sertifikat membantu memperkuat kredibilitas layanan Anda.',
                statusLabel: certificate == null ? 'Belum dipilih' : 'Siap',
                statusColor: certificate == null
                    ? const Color(0xFFD97706)
                    : AppTheme.brandDark,
                buttonLabel: certificate == null
                    ? 'Pilih sertifikat'
                    : 'Ganti sertifikat',
                fileName: certificate?.path.split('/').last,
                fileDetail: certificate == null
                    ? null
                    : _formatFileSize(certificate!.lengthSync()),
                onPressed: onPickCertificate,
                helper: const [
                  _RequirementItem(label: 'Format PDF, JPG, atau PNG'),
                  _RequirementItem(label: 'Ukuran maksimal 10MB'),
                ],
                errorText: backendError('provider_certificate'),
              ),
              if (isUploading) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAF7),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppTheme.brand.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.cloud_upload_outlined,
                              color: AppTheme.brandDark,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Mengunggah dokumen Anda',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${(uploadProgress * 100).toStringAsFixed(0)}%',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: uploadProgress,
                          minHeight: 10,
                          backgroundColor: const Color(0xFFE5E7EB),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pastikan aplikasi tetap terbuka sampai proses selesai.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

String _formatFileSize(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
  return '$bytes B';
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.statusColor,
    required this.buttonLabel,
    required this.onPressed,
    required this.helper,
    this.fileName,
    this.fileDetail,
    this.errorText,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String statusLabel;
  final Color statusColor;
  final String buttonLabel;
  final String? fileName;
  final String? fileDetail;
  final Future<void> Function() onPressed;
  final List<Widget> helper;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.brand.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppTheme.brandDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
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
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(buttonLabel),
            ),
          ),
          const SizedBox(height: 12),
          if (fileName != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.brandDark,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (fileDetail != null)
                          Text(
                            fileDetail!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Wrap(spacing: 8, runSpacing: 8, children: helper),
          if (errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              errorText!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFFB91C1C),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RequirementItem extends StatelessWidget {
  const _RequirementItem({required this.label});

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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 14,
            color: AppTheme.brandDark,
          ),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
