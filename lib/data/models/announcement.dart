/// Données de l'annonce d'anniversaire annuelle (§4.6, EF-91, EF-101).
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.name,
    required this.message,
    required this.month,
    required this.day,
    required this.enabled,
    this.maxParticles = 150,
    this.sound = false,
  });

  final String id;
  final String title;
  final String name;
  final String message;
  final int month;
  final int day;
  final bool enabled;
  final int maxParticles;
  final bool sound;

  /// Valeurs intégrées par défaut si Supabase et le cache sont indisponibles.
  static const Announcement fallback = Announcement(
    id: 'founder-birthday',
    title: 'Joyeux anniversaire !',
    name: 'Monsieur Gaëtan MVIBUNDULU',
    message:
        "Toute l'équipe Brigi+ Scan vous souhaite une merveilleuse journée.",
    month: 12,
    day: 30,
    enabled: true,
    maxParticles: 150,
    sound: false,
  );

  static const List<String> _frenchMonths = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  /// Formate la date de l'annonce avec l'année courante (ex. « 30 décembre 2026 »).
  String formatFrenchDate(DateTime now) {
    final safeMonth = month.clamp(1, 12);
    return '$day ${_frenchMonths[safeMonth - 1]} ${now.year}';
  }

  factory Announcement.fromJson(Map<String, dynamic> json) {
    final rawMaxParticles = json['maxParticles'] ?? json['max_particles'];
    final maxParticles = rawMaxParticles is int
        ? rawMaxParticles.clamp(0, 150)
        : fallback.maxParticles;

    return Announcement(
      id: (json['id'] as String?) ?? fallback.id,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? (json['title'] as String).trim()
          : fallback.title,
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : fallback.name,
      message: (json['message'] as String?)?.trim().isNotEmpty == true
          ? (json['message'] as String).trim()
          : fallback.message,
      month: json['month'] is int ? (json['month'] as int).clamp(1, 12) : 12,
      day: json['day'] is int ? (json['day'] as int).clamp(1, 31) : 30,
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      maxParticles: maxParticles,
      sound: json['sound'] is bool ? json['sound'] as bool : false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'name': name,
      'message': message,
      'month': month,
      'day': day,
      'enabled': enabled,
      'maxParticles': maxParticles,
      'sound': sound,
    };
  }
}
