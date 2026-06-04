class UserPreferences {
  final String userId;
  final String language; // 'fr' ou 'en'
  final String currency; // 'XOF', 'EUR', 'USD'
  final bool enableNotifications;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserPreferences({
    required this.userId,
    this.language = 'fr',
    this.currency = 'XOF',
    this.enableNotifications = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'language': language,
      'currency': currency,
      'enableNotifications': enableNotifications,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      userId: json['userId'] ?? '',
      language: json['language'] ?? 'fr',
      currency: json['currency'] ?? 'XOF',
      enableNotifications: json['enableNotifications'] ?? true,
      createdAt: json['createdAt'] is String
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] is String
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
    );
  }

  factory UserPreferences.empty(String userId) {
    return UserPreferences(
      userId: userId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  UserPreferences copyWith({
    String? userId,
    String? language,
    String? currency,
    bool? enableNotifications,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserPreferences(
      userId: userId ?? this.userId,
      language: language ?? this.language,
      currency: currency ?? this.currency,
      enableNotifications: enableNotifications ?? this.enableNotifications,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
