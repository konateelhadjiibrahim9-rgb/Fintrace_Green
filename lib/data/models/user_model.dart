class UserModel {
  final String id;
  final String uid; // Pour compatibilité backend
  final String email;
  final String fullName;
  final String? phoneNumber;
  final String? profileImage;
  final bool isActive;
  final String role;
  final bool isAdmin;
  final String subscription;
  final Map<String, dynamic> profile;
  final Map<String, dynamic> segmentation;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Champs d'abonnement détaillés
  final String? subscriptionStatus;
  final DateTime? subscriptionStartDate;
  final DateTime? subscriptionEndDate;

  // Champs de statistiques
  final int? totalTransactions;
  final double? totalSpent;
  final double? carbonFootprint;
  final double? esgScore;

  // Préférences ESG
  final Map<String, dynamic>? esgPreferences;

  UserModel({
    required this.id,
    required this.uid,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    this.profileImage,
    this.isActive = true,
    this.role = 'user',
    this.isAdmin = false,
    this.subscription = 'free',
    this.profile = const {},
    this.segmentation = const {},
    required this.createdAt,
    required this.updatedAt,
    this.subscriptionStatus,
    this.subscriptionStartDate,
    this.subscriptionEndDate,
    this.totalTransactions,
    this.totalSpent,
    this.carbonFootprint,
    this.esgScore,
    this.esgPreferences,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? json['uid'] as String,
      uid: json['uid'] as String? ?? json['id'] as String,
      email: json['email'] as String,
      fullName: json['fullName'] as String? ?? json['email'] as String,
      phoneNumber: json['phoneNumber'] as String?,
      profileImage: json['profileImage'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      role: json['role'] as String? ?? 'user',
      isAdmin: json['isAdmin'] as bool? ?? false,
      subscription: json['subscription'] as String? ?? 'free',
      profile: json['profile'] as Map<String, dynamic>? ?? {},
      segmentation: json['segmentation'] as Map<String, dynamic>? ?? {},
      createdAt: json['createdAt'] is DateTime
          ? json['createdAt'] as DateTime
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] is DateTime
          ? json['updatedAt'] as DateTime
          : DateTime.parse(json['updatedAt'] as String),
      subscriptionStatus: json['subscription']?['status'] as String?,
      subscriptionStartDate: json['subscription']?['startDate'] != null
          ? (json['subscription']['startDate'] is DateTime
                ? json['subscription']['startDate'] as DateTime
                : DateTime.parse(json['subscription']['startDate'] as String))
          : null,
      subscriptionEndDate: json['subscription']?['endDate'] != null
          ? (json['subscription']['endDate'] is DateTime
                ? json['subscription']['endDate'] as DateTime
                : DateTime.parse(json['subscription']['endDate'] as String))
          : null,
      totalTransactions: json['stats']?['totalTransactions'] as int?,
      totalSpent: json['stats']?['totalSpent']?.toDouble(),
      carbonFootprint: json['stats']?['carbonFootprint']?.toDouble(),
      esgScore: json['stats']?['esgScore']?.toDouble(),
      esgPreferences: json['esgPreferences'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'profileImage': profileImage,
      'isActive': isActive,
      'role': role,
      'isAdmin': isAdmin,
      'subscriptionPlan': subscription,
      'profile': profile,
      'segmentation': segmentation,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'subscription': {
        'plan': subscription,
        'status': subscriptionStatus,
        'startDate': subscriptionStartDate?.toIso8601String(),
        'endDate': subscriptionEndDate?.toIso8601String(),
      },
      'stats': {
        'totalTransactions': totalTransactions,
        'totalSpent': totalSpent,
        'carbonFootprint': carbonFootprint,
        'esgScore': esgScore,
      },
      'esgPreferences': esgPreferences,
    };
  }

  UserModel copyWith({
    String? id,
    String? uid,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? profileImage,
    bool? isActive,
    String? role,
    bool? isAdmin,
    String? subscription,
    Map<String, dynamic>? profile,
    Map<String, dynamic>? segmentation,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? subscriptionStatus,
    DateTime? subscriptionStartDate,
    DateTime? subscriptionEndDate,
    int? totalTransactions,
    double? totalSpent,
    double? carbonFootprint,
    double? esgScore,
    Map<String, dynamic>? esgPreferences,
  }) {
    return UserModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImage: profileImage ?? this.profileImage,
      isActive: isActive ?? this.isActive,
      role: role ?? this.role,
      isAdmin: isAdmin ?? this.isAdmin,
      subscription: subscription ?? this.subscription,
      profile: profile ?? this.profile,
      segmentation: segmentation ?? this.segmentation,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionStartDate:
          subscriptionStartDate ?? this.subscriptionStartDate,
      subscriptionEndDate: subscriptionEndDate ?? this.subscriptionEndDate,
      totalTransactions: totalTransactions ?? this.totalTransactions,
      totalSpent: totalSpent ?? this.totalSpent,
      carbonFootprint: carbonFootprint ?? this.carbonFootprint,
      esgScore: esgScore ?? this.esgScore,
      esgPreferences: esgPreferences ?? this.esgPreferences,
    );
  }
}
