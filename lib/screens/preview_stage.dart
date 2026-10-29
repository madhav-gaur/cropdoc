import 'dart:io';

import 'package:cropdoc/components/buttons.dart';
import 'package:cropdoc/themes/app_colors.dart';
import 'package:flutter/material.dart';

class PreviewStage extends StatelessWidget {
  final String? imagePath;
  final VoidCallback onRetake;
  final VoidCallback onContinue;

  const PreviewStage({
    super.key,
    required this.imagePath,
    required this.onRetake,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 330,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: imagePath != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.file(File(imagePath!), fit: BoxFit.cover),
                )
              : Icon(Icons.eco_rounded, size: 220, color: AppColors.leaf),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(label: 'Retake', onPressed: onRetake),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(label: 'Continue', onPressed: onContinue),
            ),
          ],
        ),
      ],
    ),
  );
}
