// Tujuan: Menjaga kompatibilitas widget state umum dan meneruskan ke komponen UI baru.
// Caller: Screen-screen lama yang masih mengimpor common_widgets.dart.
// Dependensi: app_ui.dart.
// Main Functions: CenterLoading, EmptyState.
// Side Effects: Tidak ada; rendering UI state.

import 'package:flutter/material.dart';

import 'app_ui.dart';

export 'app_ui.dart' show CenterLoading;

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AppMessageState(title: 'Belum ada data', message: message);
  }
}
