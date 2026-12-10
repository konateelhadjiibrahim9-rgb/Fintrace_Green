class BusinessModel {
  final String id;
  final String name;
  final String? legalName;
  final String businessType;
  final String currency;
  final String status;
  final String role;
  final String ownerUid;

  const BusinessModel({
    required this.id,
    required this.name,
    this.legalName,
    required this.businessType,
    required this.currency,
    required this.status,
    required this.role,
    required this.ownerUid,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) => BusinessModel(
    id: json['id'] as String,
    name: json['name'] as String,
    legalName: json['legalName'] as String?,
    businessType: json['businessType'] as String? ?? 'merchant',
    currency: json['currency'] as String? ?? 'XOF',
    status: json['status'] as String? ?? 'active',
    role: json['role'] as String? ?? 'viewer',
    ownerUid: json['ownerUid'] as String? ?? '',
  );
}

class BusinessMemberModel {
  final String uid;
  final String? email;
  final String? displayName;
  final String role;
  final String status;

  const BusinessMemberModel({
    required this.uid,
    this.email,
    this.displayName,
    required this.role,
    required this.status,
  });

  factory BusinessMemberModel.fromJson(Map<String, dynamic> json) =>
      BusinessMemberModel(
        uid: json['uid'] as String,
        email: json['email'] as String?,
        displayName: json['displayName'] as String?,
        role: json['role'] as String? ?? 'viewer',
        status: json['status'] as String? ?? 'active',
      );
}
