/// Types d'anomalies détectées pendant le scan (EF-73, EF-74).
enum AnomalyType {
  pest,
  unhealthy,
  other;

  static AnomalyType fromDb(String? raw) {
    return switch (raw) {
      'pest' => AnomalyType.pest,
      'unhealthy' => AnomalyType.unhealthy,
      _ => AnomalyType.other,
    };
  }

  String get dbValue => name;

  String get frenchLabel => switch (this) {
        AnomalyType.pest => 'Foyer de parasites',
        AnomalyType.unhealthy => 'Culture affaiblie',
        AnomalyType.other => 'Stress hydrique',
      };
}

class FarmPoint {
  const FarmPoint(this.x, this.y);
  final double x;
  final double y;

  factory FarmPoint.fromJson(Map<String, dynamic> json) {
    return FarmPoint(
      (json['x'] as num?)?.toDouble() ?? 0.5,
      (json['y'] as num?)?.toDouble() ?? 0.5,
    );
  }
}

class FarmField {
  const FarmField({
    required this.id,
    required this.name,
    required this.crop,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String id;
  final String name;
  final String crop;
  final double x;
  final double y;
  final double width;
  final double height;

  factory FarmField.fromJson(Map<String, dynamic> json) {
    return FarmField(
      id: (json['id'] as String?) ?? 'north-wheat',
      name: (json['name'] as String?) ?? 'North Wheat',
      crop: (json['crop'] as String?) ?? 'Blé',
      x: (json['x'] as num?)?.toDouble() ?? 0.2,
      y: (json['y'] as num?)?.toDouble() ?? 0.14,
      width: (json['width'] as num?)?.toDouble() ?? 0.58,
      height: (json['height'] as num?)?.toDouble() ?? 0.36,
    );
  }
}

class FarmAnomaly {
  const FarmAnomaly({
    required this.id,
    required this.type,
    required this.fieldName,
    required this.label,
    required this.x,
    required this.y,
    required this.radius,
  });

  final String id;
  final AnomalyType type;
  final String fieldName;
  final String label;
  final double x;
  final double y;
  final double radius;

  factory FarmAnomaly.fromJson(Map<String, dynamic> json) {
    final type = AnomalyType.fromDb(json['type'] as String?);
    final fieldName = (json['fieldName'] as String?) ?? 'North Wheat';
    return FarmAnomaly(
      id: (json['id'] as String?) ?? '',
      type: type,
      fieldName: fieldName,
      label: (json['label'] as String?) ??
          '${type.frenchLabel} détecté · $fieldName',
      x: (json['x'] as num?)?.toDouble() ?? 0.5,
      y: (json['y'] as num?)?.toDouble() ?? 0.3,
      radius: (json['radius'] as num?)?.toDouble() ?? 0.045,
    );
  }
}

class FarmTree {
  const FarmTree({required this.x, required this.y, required this.scale});
  final double x;
  final double y;
  final double scale;

  factory FarmTree.fromJson(Map<String, dynamic> json) {
    return FarmTree(
      x: (json['x'] as num?)?.toDouble() ?? 0.1,
      y: (json['y'] as num?)?.toDouble() ?? 0.2,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

/// Configuration complète d'une ferme (§4.4).
class FarmModel {
  const FarmModel({
    required this.id,
    required this.name,
    required this.helipad,
    required this.helipadRadius,
    required this.pondCenter,
    required this.pondRx,
    required this.pondRy,
    required this.paths,
    required this.trees,
    required this.fields,
    required this.explorationPath,
    required this.anomalies,
  });

  final String id;
  final String name;
  final FarmPoint helipad;
  final double helipadRadius;
  final FarmPoint pondCenter;
  final double pondRx;
  final double pondRy;
  final List<List<FarmPoint>> paths;
  final List<FarmTree> trees;
  final List<FarmField> fields;
  final List<FarmPoint> explorationPath;
  final List<FarmAnomaly> anomalies;

  FarmField get primaryField =>
      fields.isNotEmpty ? fields.first : fallback.fields.first;

  static const FarmModel fallback = FarmModel(
    id: 'default-farm',
    name: 'Ferme Brigi+ Nord',
    helipad: FarmPoint(0.16, 0.80),
    helipadRadius: 0.055,
    pondCenter: FarmPoint(0.78, 0.74),
    pondRx: 0.11,
    pondRy: 0.07,
    paths: [
      [FarmPoint(0.16, 0.80), FarmPoint(0.50, 0.62), FarmPoint(0.50, 0.25)],
      [FarmPoint(0.18, 0.56), FarmPoint(0.82, 0.56)],
    ],
    trees: [
      FarmTree(x: 0.08, y: 0.22, scale: 1.0),
      FarmTree(x: 0.11, y: 0.42, scale: 0.9),
      FarmTree(x: 0.88, y: 0.20, scale: 1.1),
      FarmTree(x: 0.91, y: 0.48, scale: 0.95),
      FarmTree(x: 0.64, y: 0.84, scale: 0.85),
      FarmTree(x: 0.36, y: 0.86, scale: 0.9),
    ],
    fields: [
      FarmField(
        id: 'north-wheat',
        name: 'North Wheat',
        crop: 'Blé',
        x: 0.20,
        y: 0.14,
        width: 0.58,
        height: 0.36,
      ),
    ],
    explorationPath: [
      FarmPoint(0.16, 0.80),
      FarmPoint(0.22, 0.55),
      FarmPoint(0.76, 0.58),
      FarmPoint(0.74, 0.26),
      FarmPoint(0.26, 0.22),
      FarmPoint(0.22, 0.34),
    ],
    anomalies: [
      FarmAnomaly(
        id: 'anom-pest-1',
        type: AnomalyType.pest,
        fieldName: 'North Wheat',
        label: 'Foyer de parasites détecté · North Wheat',
        x: 0.38,
        y: 0.25,
        radius: 0.045,
      ),
      FarmAnomaly(
        id: 'anom-unhealthy-1',
        type: AnomalyType.unhealthy,
        fieldName: 'North Wheat',
        label: 'Culture affaiblie détectée · North Wheat',
        x: 0.61,
        y: 0.32,
        radius: 0.05,
      ),
      FarmAnomaly(
        id: 'anom-other-1',
        type: AnomalyType.other,
        fieldName: 'North Wheat',
        label: 'Stress hydrique détecté · North Wheat',
        x: 0.49,
        y: 0.41,
        radius: 0.04,
      ),
    ],
  );

  factory FarmModel.fromJson(Map<String, dynamic> json) {
    final config = (json['config'] as Map<String, dynamic>?) ?? json;
    final helipadJson = config['helipad'] as Map<String, dynamic>?;
    final pondJson = config['pond'] as Map<String, dynamic>?;

    final rawPaths = (config['paths'] as List?) ?? const [];
    final paths = rawPaths
        .whereType<List>()
        .map(
          (line) => line
              .whereType<Map<String, dynamic>>()
              .map(FarmPoint.fromJson)
              .toList(),
        )
        .toList();

    final rawTrees = (config['trees'] as List?) ?? const [];
    final trees = rawTrees
        .whereType<Map<String, dynamic>>()
        .map(FarmTree.fromJson)
        .toList();

    final rawFields = (config['fields'] as List?) ?? const [];
    final fields = rawFields
        .whereType<Map<String, dynamic>>()
        .map(FarmField.fromJson)
        .toList();

    final rawPath = (config['explorationPath'] as List?) ?? const [];
    final explorationPath = rawPath
        .whereType<Map<String, dynamic>>()
        .map(FarmPoint.fromJson)
        .toList();

    final rawAnomalies = (config['anomalies'] as List?) ?? const [];
    final anomalies = rawAnomalies
        .whereType<Map<String, dynamic>>()
        .map(FarmAnomaly.fromJson)
        .toList();

    return FarmModel(
      id: (json['id'] as String?) ?? fallback.id,
      name: (json['name'] as String?) ?? fallback.name,
      helipad: helipadJson != null
          ? FarmPoint.fromJson(helipadJson)
          : fallback.helipad,
      helipadRadius:
          (helipadJson?['radius'] as num?)?.toDouble() ?? fallback.helipadRadius,
      pondCenter: pondJson != null
          ? FarmPoint.fromJson(pondJson)
          : fallback.pondCenter,
      pondRx: (pondJson?['rx'] as num?)?.toDouble() ?? fallback.pondRx,
      pondRy: (pondJson?['ry'] as num?)?.toDouble() ?? fallback.pondRy,
      paths: paths.isNotEmpty ? paths : fallback.paths,
      trees: trees.isNotEmpty ? trees : fallback.trees,
      fields: fields.isNotEmpty ? fields : fallback.fields,
      explorationPath: explorationPath.isNotEmpty
          ? explorationPath
          : fallback.explorationPath,
      anomalies: anomalies.isNotEmpty ? anomalies : fallback.anomalies,
    );
  }
}
