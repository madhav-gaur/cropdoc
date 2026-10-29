
import 'dart:io';

import 'package:cropdoc/themes/app_colors.dart';
import 'package:cropdoc/themes/app_fonts.dart';
import 'package:flutter/material.dart';

class AnalyzingStage extends StatelessWidget {
  final String imagePath;

  const AnalyzingStage({
    super.key,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Selected Image
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.file(
              File(imagePath),
              height: 280,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 280,
                  color: AppColors.surface,
                  child: const Icon(
                    Icons.eco_rounded,
                    color: AppColors.tertiary,
                    size: 64,
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 32),

          // Loading Indicator
          const Center(
            child: SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.tertiary,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Title
          Text(
            'Analyzing Your Crop',
            textAlign: TextAlign.center,
            style: AppFonts.screenTitle.copyWith(
              color: AppColors.primary,
              fontSize: 22,
            ),
          ),

          const SizedBox(height: 12),

          // Description
          Text(
            'Please wait while we examine your leaf '
            'and check for possible diseases.',
            textAlign: TextAlign.center,
            style: AppFonts.caption.copyWith(
              color: AppColors.muted,
              fontSize: 14,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 28),

          // Information Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.tertiary,
                  size: 22,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This process may take a few seconds. '
                    'Please keep the app open.',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      height: 1.5,
                    ),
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
// ```
