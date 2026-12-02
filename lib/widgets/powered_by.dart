import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';

/// "Powered by github.com/sanjusk45" footer; tapping opens the GitHub page
/// in the browser.
class PoweredBy extends StatelessWidget {
  const PoweredBy({super.key});

  static final Uri _profile = Uri.parse('https://github.com/sanjusk45');

  Future<void> _open(BuildContext context) async {
    final ok = await launchUrl(_profile, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open github.com/sanjusk45')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _open(context),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.code_rounded, size: 16, color: AppColors.textMuted),
              SizedBox(width: 6),
              Text('Powered by ', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              Text(
                'github.com/sanjusk45',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
