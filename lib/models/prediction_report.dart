class PredictionReport {
  final String crop;
  final String disease;
  final String label;
  final double confidence;
  final double? leafConfidence;
  final bool isHealthy;
  final bool isUncertain;
  final bool isLeaf;
  final bool lowConfidence;
  final String? message;
  final String? disclaimer;
  final String? modelVersion;
  final double? inferenceTimeMs;
  final double? pathologyMass;
  final List<PredictionCandidate> candidates;
  final List<String> recommendations;

  const PredictionReport({
    required this.crop,
    required this.disease,
    required this.label,
    required this.confidence,
    required this.leafConfidence,
    required this.isHealthy,
    required this.isUncertain,
    required this.isLeaf,
    required this.lowConfidence,
    required this.message,
    required this.disclaimer,
    required this.modelVersion,
    required this.inferenceTimeMs,
    required this.pathologyMass,
    required this.candidates,
    required this.recommendations,
  });

  factory PredictionReport.fromJson(Map<String, Object?> json) {
    final prediction = _asStringMap(json['prediction']);
    final stage1 = _asStringMap(json['stage1_leaf']);
    final stage2 = _asStringMap(json['stage2_disease']);
    final diseaseValue =
        _stringValue(stage2['disease']) ??
        _stringValue(prediction['disease']) ??
        _stringValue(json['predictedDisease']) ??
        _stringValue(prediction['label']) ??
        _stringValue(json['label']);
    final crop =
        _stringValue(stage1['identified_crop']) ??
        _stringValue(prediction['crop']) ??
        _stringValue(json['crop']) ??
        _cropFromLabel(_stringValue(prediction['label']) ?? '');
    final disease = _displayName(diseaseValue ?? 'Prediction unavailable');
    final label =
        _stringValue(prediction['label']) ??
        _stringValue(json['label']) ??
        '${crop}___${diseaseValue ?? 'unknown'}';
    final confidence = _confidence(
      stage2['confidence'] ?? prediction['confidence'] ?? json['confidence'],
    );
    final healthyValue =
        stage2['is_healthy'] ?? prediction['is_healthy'] ?? json['is_healthy'];
    final status = _stringValue(json['status'])?.toLowerCase();
    final candidates =
        _candidateList(stage2['candidates']) ??
        _candidateList(json['top_k']) ??
        const <PredictionCandidate>[];

    return PredictionReport(
      crop: crop,
      disease: disease,
      label: label,
      confidence: confidence ?? 0,
      leafConfidence: _confidence(stage1['confidence']),
      isHealthy: healthyValue is bool
          ? healthyValue
          : disease.toLowerCase().contains('healthy'),
      isUncertain: json['low_confidence'] == true || status == 'uncertain',
      isLeaf: json['is_leaf'] == true,
      lowConfidence: json['low_confidence'] == true,
      message: _stringValue(json['message']),
      disclaimer: _stringValue(json['disclaimer']),
      modelVersion: _stringValue(json['model_version']),
      inferenceTimeMs: _number(json['inference_time_ms']),
      pathologyMass: _confidence(stage2['pathology_mass']),
      candidates: candidates,
      recommendations: _stringList(json['guidance']),
    );
  }

  static String _displayName(String value) =>
      value.replaceAll('___', ' - ').replaceAll('_', ' ');

  static String _cropFromLabel(String label) {
    final parts = label.split('___');
    return parts.length > 1 ? _displayName(parts.first) : 'Unknown crop';
  }

  static Map<String, Object?> _asStringMap(Object? value) {
    if (value is! Map) return const {};
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  static String? _stringValue(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static double? _number(Object? value) =>
      value is num ? value.toDouble() : null;

  static double? _confidence(Object? value) =>
      _number(value)?.clamp(0, 1).toDouble();

  static List<String> _stringList(Object? value) =>
      value is List ? value.whereType<String>().toList(growable: false) : [];

  static List<PredictionCandidate>? _candidateList(Object? value) {
    if (value is! List) return null;
    return value
        .whereType<Map>()
        .map((candidate) {
          final mapped = _asStringMap(candidate);
          final rawLabel =
              _stringValue(mapped['disease']) ??
              _stringValue(mapped['label']) ??
              _stringValue(mapped['crop']) ??
              'Unknown';
          return PredictionCandidate(
            label: _displayName(rawLabel),
            confidence: _confidence(mapped['confidence']) ?? 0,
          );
        })
        .toList(growable: false);
  }
}

class PredictionCandidate {
  final String label;
  final double confidence;

  const PredictionCandidate({required this.label, required this.confidence});
}
