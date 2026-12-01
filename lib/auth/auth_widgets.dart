import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Dark filled input used on every auth form.
InputDecoration authInputDecoration(String label, IconData icon, {Widget? suffix}) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textMuted),
      prefixIcon: Icon(icon, color: AppColors.textMuted),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
    );

final RegExp emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? v) =>
    (v == null || !emailPattern.hasMatch(v.trim())) ? 'Enter a valid Gmail / email address' : null;

/// Full-width green pill button with a loading state.
class AuthButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onPressed;
  final Color color;
  const AuthButton({super.key, required this.label, required this.loading, required this.onPressed, this.color = AppColors.accent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: color.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onAccent))
            : Text(label, style: const TextStyle(color: AppColors.onAccent, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class AuthError extends StatelessWidget {
  final String? message;
  const AuthError(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Color(0xFFE53935).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Color(0xFFE53935), size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message!, style: TextStyle(color: Color(0xFFE53935)))),
        ],
      ),
    );
  }
}

/// Keeps auth forms readable on wide web screens.
class AuthWidth extends StatelessWidget {
  final Widget child;
  const AuthWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: child));
}
