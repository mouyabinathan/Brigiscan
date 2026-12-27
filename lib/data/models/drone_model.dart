/// Modèle représentant un drone du catalogue (§4.1).
class DroneModel {
  const DroneModel({
    required this.id,
    required this.name,
    required this.label,
    required this.description,
    required this.enduranceMin,
    required this.speedKmh,
    required this.cameraMp,
    required this.rotors,
    this.active = true,
  });

  final String id;
  final String name;
  final String label;
  final String description;
  final int enduranceMin;
  final int speedKmh;
  final int cameraMp;
  final int rotors;
  final bool active;

  /// Estime l'autonomie restante selon le niveau de batterie (§4.1).
  /// Ex. Condor X8 (45 min) à 64 % -> round(45 * 0.64) = 29 min.
  int estimatedMinutesForBattery(int batteryPercent) {
    final clamped = batteryPercent.clamp(0, 100);
    return (enduranceMin * clamped / 100).round();
  }

  /// Catalogue local de secours garanti si Supabase et les assets échouent.
  static const List<DroneModel> fallbackCatalog = [
    DroneModel(
      id: 'sparrow-s4',
      name: 'Sparrow S4',
      label: 'Léger',
      description:
          'Compact et agile pour le repérage rapide des petites parcelles.',
      enduranceMin: 28,
      speedKmh: 72,
      cameraMp: 24,
      rotors: 4,
    ),
    DroneModel(
      id: 'kestrel-h6',
      name: 'Kestrel H6',
      label: 'Équilibré',
      description: 'Six rotors et un capteur multispectral polyvalent.',
      enduranceMin: 38,
      speedKmh: 64,
      cameraMp: 48,
      rotors: 6,
    ),
    DroneModel(
      id: 'condor-x8',
      name: 'Condor X8',
      label: 'Grandes fermes',
      description: 'Cartographie des exploitations entières en un seul vol.',
      enduranceMin: 45,
      speedKmh: 50,
      cameraMp: 61,
      rotors: 8,
    ),
  ];

  static const String defaultDroneId = 'kestrel-h6';

  factory DroneModel.fromJson(Map<String, dynamic> json) {
    return DroneModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      enduranceMin: (json['endurance_min'] as num?)?.round() ?? 30,
      speedKmh: (json['speed_kmh'] as num?)?.round() ?? 50,
      cameraMp: (json['camera_mp'] as num?)?.round() ?? 24,
      rotors: (json['rotors'] as num?)?.round() ?? 4,
      active: json['active'] is bool ? json['active'] as bool : true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'label': label,
      'description': description,
      'endurance_min': enduranceMin,
      'speed_kmh': speedKmh,
      'camera_mp': cameraMp,
      'rotors': rotors,
      'active': active,
    };
  }
}
