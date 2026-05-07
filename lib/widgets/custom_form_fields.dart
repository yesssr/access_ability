// Tujuan: Menyediakan wrapper field form bersama agar screen-screen auth dan form lain punya input yang konsisten.
// Caller: Screen autentikasi dan screen form lain yang butuh text field berlabel.
// Dependensi: Material TextFormField dan formatter Flutter.
// Main Functions: LabeledTextField.build.
// Side Effects: Tidak ada; hanya rendering input form reusable.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    this.controller,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.onChanged,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(labelText: label),
    );
  }
}
