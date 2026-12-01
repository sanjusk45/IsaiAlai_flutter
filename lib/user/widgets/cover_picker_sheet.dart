import 'package:flutter/material.dart';
import 'cover_image.dart';
import 'image_picker_helper.dart';
import '../../theme/app_colors.dart';

/// Lets the user pick artwork from [choices] or from their device.
/// Returns the chosen image URI, or null if cancelled.
Future<String?> showCoverPicker(BuildContext context, {required List<String> choices, String title = 'Choose Cover'}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.accent),
              title: const Text('Choose from device'),
              onTap: () async {
                final picked = await pickImage();
                if (picked != null && ctx.mounted) Navigator.pop(ctx, picked.uri);
              },
            ),
            const SizedBox(height: 8),
            Flexible(
              child: GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: choices
                    .map((url) => GestureDetector(
                          onTap: () => Navigator.pop(ctx, url),
                          child: CoverImage(url, borderRadius: BorderRadius.circular(6)),
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
