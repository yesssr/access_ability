// Tujuan: Menyediakan helper pemilihan media mobile-native untuk kamera, galeri, dan file picker agar flow upload terasa konsisten.
// Caller: Screen registrasi provider, profil user, dan upload sertifikat provider.
// Dependensi: file_picker, image_picker, Material bottom sheet, dart:io File.
// Main Functions: AppMediaPicker.pickImageFile, AppMediaPicker.pickDocumentOrImageFile.
// Side Effects: Membuka kamera, galeri, atau file picker perangkat sesuai pilihan pengguna.

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AppMediaPicker {
  AppMediaPicker._();

  static final ImagePicker _imagePicker = ImagePicker();

  static Future<File?> pickImageFile(
    BuildContext context, {
    String title = 'Pilih foto',
    int imageQuality = 90,
  }) async {
    final choice = await _showSourceSheet(
      context,
      title: title,
      options: const [
        _PickerOption(
          source: _PickerSource.camera,
          icon: Icons.photo_camera_outlined,
          title: 'Ambil dengan kamera',
          subtitle: 'Gunakan kamera perangkat untuk foto baru.',
        ),
        _PickerOption(
          source: _PickerSource.gallery,
          icon: Icons.photo_library_outlined,
          title: 'Pilih dari galeri',
          subtitle: 'Gunakan gambar yang sudah ada di perangkat.',
        ),
      ],
    );

    if (choice == null) {
      return null;
    }

    final xFile = await _imagePicker.pickImage(
      source: choice == _PickerSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: imageQuality,
    );

    if (xFile == null) {
      return null;
    }
    return File(xFile.path);
  }

  static Future<File?> pickDocumentOrImageFile(
    BuildContext context, {
    String title = 'Pilih dokumen',
    List<String> allowedExtensions = const ['pdf', 'jpg', 'jpeg', 'png'],
    int imageQuality = 90,
  }) async {
    final choice = await _showSourceSheet(
      context,
      title: title,
      options: const [
        _PickerOption(
          source: _PickerSource.camera,
          icon: Icons.photo_camera_outlined,
          title: 'Ambil dengan kamera',
          subtitle: 'Cocok untuk dokumen atau sertifikat dalam bentuk foto.',
        ),
        _PickerOption(
          source: _PickerSource.gallery,
          icon: Icons.photo_library_outlined,
          title: 'Pilih gambar dari galeri',
          subtitle: 'Gunakan gambar sertifikat yang sudah tersimpan.',
        ),
        _PickerOption(
          source: _PickerSource.file,
          icon: Icons.folder_open_outlined,
          title: 'Pilih file dari perangkat',
          subtitle: 'Gunakan untuk PDF atau file gambar lain.',
        ),
      ],
    );

    if (choice == null) {
      return null;
    }

    if (choice == _PickerSource.camera || choice == _PickerSource.gallery) {
      final xFile = await _imagePicker.pickImage(
        source: choice == _PickerSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: imageQuality,
      );
      return xFile == null ? null : File(xFile.path);
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: false,
    );

    if (result == null ||
        result.files.isEmpty ||
        result.files.first.path == null) {
      return null;
    }
    return File(result.files.first.path!);
  }

  static Future<_PickerSource?> _showSourceSheet(
    BuildContext context, {
    required String title,
    required List<_PickerOption> options,
  }) {
    return showModalBottomSheet<_PickerSource>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih sumber yang paling nyaman untuk perangkat Anda.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                for (final option in options) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFF0FDF4),
                      child: Icon(option.icon, color: const Color(0xFF166534)),
                    ),
                    title: Text(option.title),
                    subtitle: Text(option.subtitle),
                    onTap: () => Navigator.of(context).pop(option.source),
                  ),
                  if (option != options.last) const Divider(height: 1),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _PickerSource { camera, gallery, file }

class _PickerOption {
  const _PickerOption({
    required this.source,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final _PickerSource source;
  final IconData icon;
  final String title;
  final String subtitle;
}
