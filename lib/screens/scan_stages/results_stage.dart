import 'dart:io';

import 'package:cropdoc/components/buttons.dart';
import 'package:cropdoc/models/prediction_report.dart';
import 'package:cropdoc/themes/app_colors.dart';
import 'package:cropdoc/themes/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ResultsStage extends StatelessWidget {
  final String? imagePath;
  final String? imageUrl;
  final Map<String, Object?> prediction;
  final bool isSaved;
  final String? saveError;

  const ResultsStage({
    super.key,
    required this.imagePath,
    this.imageUrl,
    required this.prediction,
    required this.isSaved,
    this.saveError,
  });

  @override
  Widget build(BuildContext context) {
    final report = PredictionReport.fromJson(prediction);

    return Stack(
      children: [
        Positioned(
          right: -34,
          top: 280,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.95,
              child: SvgPicture.asset(
                'assets/svg/Leaf 8.svg',
                width: 130,
                height: 150,
              ),
            ),
          ),
        ),
        Positioned(
          left: -52,
          bottom: -12,
          child: IgnorePointer(
            child: SvgPicture.asset(
              'assets/svg/Leaf 7.svg',
              width: 150,
              height: 160,
            ),
          ),
        ),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary, width: 4),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _ReportImage(imagePath: imagePath, imageUrl: imageUrl),
                ),
              ),
              const SizedBox(height: 36),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.fromLTRB(18, 18, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: report.isUncertain
                            ? const Color(0xFFFFF3CD)
                            : report.isHealthy
                            ? AppColors.successSurface
                            : AppColors.errorSurface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            report.isHealthy
                                ? Icons.check_circle_rounded
                                : report.isUncertain
                                ? Icons.info_rounded
                                : Icons.warning_rounded,
                            color: report.isHealthy
                                ? AppColors.tertiary
                                : report.isUncertain
                                ? const Color(0xFF8A6500)
                                : AppColors.error,
                            size: 17,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            report.isUncertain
                                ? 'Low confidence result'
                                : report.isHealthy
                                ? 'Healthy leaf'
                                : report.isLeaf
                                ? 'Disease detected'
                                : 'Leaf not confirmed',
                            style: AppFonts.button.copyWith(
                              color: report.isHealthy
                                  ? AppColors.tertiary
                                  : report.isUncertain
                                  ? const Color(0xFF8A6500)
                                  : AppColors.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      report.disease,
                      style: AppFonts.screenTitle.copyWith(
                        color: AppColors.primary,
                        fontSize: 25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${report.crop} leaf',
                      style: AppFonts.caption.copyWith(
                        color: AppColors.muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ConfidenceTile(
                      title: 'Disease confidence',
                      confidence: report.confidence,
                    ),
                    if (report.message != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        report.message!,
                        style: AppFonts.caption.copyWith(
                          color: AppColors.primary,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (report.candidates.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Possible diagnoses',
                        style: AppFonts.screenTitle.copyWith(
                          color: AppColors.primary,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final candidate in report.candidates.take(3))
                        _CandidateRow(candidate: candidate),
                    ],
                    if (report.recommendations.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Recommendations',
                        style: AppFonts.screenTitle.copyWith(
                          color: AppColors.primary,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final recommendation in report.recommendations)
                        _Recommendation(text: recommendation),
                    ],
                    if (report.disclaimer != null) ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3CD),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          report.disclaimer!,
                          style: AppFonts.caption.copyWith(
                            color: const Color(0xFF6D550E),
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                    if (report.modelVersion != null ||
                        report.inferenceTimeMs != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        [
                          if (report.modelVersion != null)
                            'Model ${report.modelVersion}',
                          if (report.inferenceTimeMs != null)
                            '${report.inferenceTimeMs!.round()} ms inference',
                        ].join('  ·  '),
                        style: AppFonts.caption.copyWith(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentGeometry.bottomRight,
                child: SecondaryButton(
                  label: 'Saved',
                  onPressed: null,
                  width: 120,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportImage extends StatelessWidget {
  final String? imagePath;
  final String? imageUrl;

  const _ReportImage({required this.imagePath, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imagePath != null && imagePath!.isNotEmpty) {
      return Image.file(
        File(imagePath!),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _networkOrPlaceholder(imageUrl),
      );
    }
    return _networkOrPlaceholder(imageUrl);
  }

  Widget _networkOrPlaceholder(String? url) {
    if (url == null || url.isEmpty) return const _ReportImagePlaceholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const _ReportImagePlaceholder(),
    );
  }
}

class _ReportImagePlaceholder extends StatelessWidget {
  const _ReportImagePlaceholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Icon(Icons.eco_rounded, color: AppColors.tertiary, size: 72),
    ),
  );
}

class _ConfidenceTile extends StatelessWidget {
  final String title;
  final double confidence;

  const _ConfidenceTile({required this.title, required this.confidence});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: AppColors.successSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${(confidence * 100).round()}%',
          style: AppFonts.screenTitle.copyWith(
            color: AppColors.primary,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: AppFonts.caption.copyWith(
            color: AppColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _CandidateRow extends StatelessWidget {
  final PredictionCandidate candidate;

  const _CandidateRow({required this.candidate});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            candidate.label,
            style: AppFonts.caption.copyWith(
              color: AppColors.primary,
              fontSize: 13,
            ),
          ),
        ),
        Text(
          '${(candidate.confidence * 100).toStringAsFixed(1)}%',
          style: AppFonts.caption.copyWith(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _Recommendation extends StatelessWidget {
  final String text;

  const _Recommendation({required this.text});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '•',
          style: TextStyle(
            color: AppColors.tertiary,
            fontSize: 18,
            height: 1.3,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppFonts.caption.copyWith(
              color: AppColors.tertiary,
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
