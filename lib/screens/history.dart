import 'dart:async';
import 'dart:developer' as developer;

import 'package:cropdoc/models/prediction_report.dart';
import 'package:cropdoc/screens/scan_stages/results_stage.dart';
import 'package:cropdoc/services/api_client.dart';
import 'package:cropdoc/services/auth_service.dart';
import 'package:cropdoc/themes/app_colors.dart';
import 'package:cropdoc/themes/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class History extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  const History({super.key, required this.onBack});

  @override
  ConsumerState<History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<History> {
  List<_ScanRecord> _scans = [];
  _HistoryFilter _selectedFilter = _HistoryFilter.all;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await ref.read(apiClientProvider).getPredictions();
      final payload = response is Map && response['data'] is Map
          ? response['data'] as Map
          : response;
      final content = payload is Map ? payload['content'] : null;
      final records = content is List
          ? content
                .whereType<Map>()
                .map(_ScanRecord.fromJson)
                .toList(growable: false)
          : <_ScanRecord>[];
      if (!mounted) return;
      setState(() {
        _scans = records;
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      developer.log(
        'Could not load scan history from the API.',
        name: 'cropdoc.history',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _error = 'Could not load scan history. Please try again.';
        _isLoading = false;
      });
    }
  }

  List<_ScanRecord> get _visibleScans => _scans.where((scan) {
    return switch (_selectedFilter) {
      _HistoryFilter.all => true,
      _HistoryFilter.unhealthy => scan.status == _ScanStatus.unhealthy,
      _HistoryFilter.healthy => scan.status == _ScanStatus.healthy,
    };
  }).toList();

  @override
  Widget build(BuildContext context) {
    final scans = _visibleScans;

    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          SizedBox(
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  'History',
                  style: AppFonts.screenTitle.copyWith(
                    color: AppColors.primary,
                    fontSize: 19,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Back to home',
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.primary,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Refresh history',
                    onPressed: _isLoading ? null : _loadHistory,
                    icon: const Icon(Icons.refresh_rounded),
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Row(
              children: [
                _FilterTab(
                  label: 'All',
                  selected: _selectedFilter == _HistoryFilter.all,
                  onTap: () =>
                      setState(() => _selectedFilter = _HistoryFilter.all),
                ),
                _FilterTab(
                  label: 'Unhealthy',
                  selected: _selectedFilter == _HistoryFilter.unhealthy,
                  onTap: () => setState(
                    () => _selectedFilter = _HistoryFilter.unhealthy,
                  ),
                ),
                _FilterTab(
                  label: 'Healthy',
                  selected: _selectedFilter == _HistoryFilter.healthy,
                  onTap: () =>
                      setState(() => _selectedFilter = _HistoryFilter.healthy),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: AppFonts.caption.copyWith(
                            color: AppColors.error,
                            fontSize: 14,
                          ),
                        ),
                        TextButton(
                          onPressed: _loadHistory,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : scans.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 54,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'No previous records',
                          textAlign: TextAlign.center,
                          style: AppFonts.screenTitle.copyWith(
                            color: AppColors.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Scan crops to view here',
                          textAlign: TextAlign.center,
                          style: AppFonts.caption.copyWith(
                            color: AppColors.primary,
                            fontSize: 14,
                            // fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 94),
                    itemCount: scans.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 4),
                    itemBuilder: (context, index) => _HistoryCard(
                      record: scans[index],
                      onTap: () => _showReport(scans[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showReport(_ScanRecord record) async {
    var reportRecord = record;
    if (record.id != null) {
      try {
        final response = await ref
            .read(apiClientProvider)
            .getPrediction(record.id!);
        final responseMap = response is Map
            ? response['data'] is Map
                  ? response['data'] as Map
                  : response
            : null;
        if (responseMap is! Map) {
          throw const FormatException(
            'The prediction detail response was not an object.',
          );
        }
        reportRecord = _ScanRecord.fromJson(responseMap, fallbackId: record.id);
      } catch (error, stackTrace) {
        developer.log(
          'Could not load prediction details for ${record.id}.',
          name: 'cropdoc.history',
          error: error,
          stackTrace: stackTrace,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not refresh report details. Showing available information.',
            ),
          ),
        );
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (reportContext) => Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.primary,
            leading: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(reportContext).pop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            title: Text(
              'Report',
              style: AppFonts.button.copyWith(
                color: AppColors.primary,
                fontSize: 16,
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                tooltip: 'Delete report',
                onPressed: () => _confirmDelete(reportRecord),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ResultsStage(
            imagePath: null,
            imageUrl: reportRecord.imageUrl,
            prediction: reportRecord.prediction,
            isSaved: true,
          ),
        ),
      ),
    );
    if (mounted) await _loadHistory();
  }

  Future<void> _confirmDelete(_ScanRecord record) async {
    final id = record.id;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This report has no ID and cannot be deleted.'),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Delete report?'),
        content: const Text('This report will be removed from your history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(apiClientProvider).deletePrediction(id);
      if (!mounted) return;
      Navigator.of(context).pop();
      await _loadHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Report deleted.')));
    } catch (error, stackTrace) {
      developer.log(
        'Could not delete prediction $id.',
        name: 'cropdoc.history',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete report: $error')),
      );
    }
  }
}

enum _HistoryFilter { all, unhealthy, healthy }

enum _ScanStatus { unhealthy, healthy }

class _ScanRecord {
  final String? id;
  final String plantName;
  final _ScanStatus status;
  final DateTime? createdAt;
  final String? imageUrl;
  final Map<String, Object?> prediction;

  const _ScanRecord({
    required this.id,
    required this.plantName,
    required this.status,
    required this.createdAt,
    required this.imageUrl,
    required this.prediction,
  });

  factory _ScanRecord.fromJson(
    Map<dynamic, dynamic> json, {
    String? fallbackId,
  }) {
    final prediction = _predictionPayload(json);
    final report = PredictionReport.fromJson(prediction);
    final statusValue = json['status'] is String
        ? (json['status'] as String).toLowerCase()
        : '';
    final healthy = report.isHealthy || statusValue == 'healthy';
    final createdAtValue = json['createdAt'];
    return _ScanRecord(
      id: _readId(json) ?? fallbackId,
      plantName: '${report.crop} - ${report.disease}',
      status: healthy ? _ScanStatus.healthy : _ScanStatus.unhealthy,
      createdAt: createdAtValue is String
          ? DateTime.tryParse(createdAtValue)
          : null,
      imageUrl: _readImageUrl(json) ?? _readImageUrl(prediction),
      prediction: prediction,
    );
  }

  static String? _readId(Map<dynamic, dynamic> json) {
    for (final key in ['id', 'predictionId', 'prediction_id', '_id']) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
    }
    return null;
  }

  static Map<String, Object?> _predictionPayload(Map<dynamic, dynamic> json) {
    final root = json.map((key, value) => MapEntry(key.toString(), value));
    for (final key in ['prediction', 'result', 'data']) {
      final nested = root[key];
      if (nested is! Map) continue;
      final nestedMap = nested.map(
        (nestedKey, nestedValue) => MapEntry(nestedKey.toString(), nestedValue),
      );
      return {
        ...root,
        ...nestedMap,
        'id': root['id'] ?? nestedMap['id'],
        'imageUrl': root['imageUrl'] ?? nestedMap['imageUrl'],
        'prediction': nestedMap,
      };
    }
    return root;
  }

  static String? _readImageUrl(Map<dynamic, dynamic> json) {
    for (final key in [
      'imageUrl',
      'imageURL',
      'image_url',
      'image',
      'thumbnailUrl',
      'thumbnail_url',
    ]) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) continue;
      final raw = value.trim();
      final uri = Uri.tryParse(raw);
      if (uri == null) continue;
      if (uri.scheme == 'https' || uri.scheme == 'http') {
        if (uri.host.isNotEmpty) return uri.toString();
        continue;
      }
      if (raw.startsWith('/')) {
        return Uri.parse(ApiClient.defaultBaseUrl)
            .resolve(raw.substring(1))
            .toString();
      }
    }
    return null;
  }
}

class _FilterTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.center,
            height: 34,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF98C978) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              style: AppFonts.caption.copyWith(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _HistoryCard extends StatelessWidget {
  final _ScanRecord record;
  final VoidCallback onTap;

  const _HistoryCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isHealthy = record.status == _ScanStatus.healthy;
    final tileColor = isHealthy
        ? const Color(0xFFEFF4D7)
        : const Color(0xFFFFE5D4);
    final badgeColor = isHealthy
        ? const Color(0xFF98C978)
        : const Color(0xFFFFCFC2);
    final badgeTextColor = isHealthy
        ? AppColors.primary
        : const Color(0xFFC52216);

    return Material(
      color: tileColor,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          height: 84,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Container(
                  width: 66,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: record.imageUrl == null
                      ? const Icon(
                          Icons.eco_rounded,
                          color: AppColors.leaf,
                          size: 36,
                        )
                      : Image.network(
                          record.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.eco_rounded,
                                color: AppColors.leaf,
                                size: 36,
                              ),
                        ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        constraints: const BoxConstraints(minWidth: 118),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          isHealthy
                              ? 'No Disease Detected'
                              : 'Disease Detected',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.caption.copyWith(
                            color: badgeTextColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        record.plantName,
                        style: AppFonts.caption.copyWith(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        record.createdAt == null
                            ? 'Date unavailable'
                            : '${record.createdAt!.toLocal().day}/'
                                  '${record.createdAt!.toLocal().month}/'
                                  '${record.createdAt!.toLocal().year}',
                        style: AppFonts.caption.copyWith(
                          color: AppColors.primary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
