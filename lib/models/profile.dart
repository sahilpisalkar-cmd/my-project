class UserProfile {
  final String id;
  final String name;
  final String mobile;
  final String upiId;
  final String bankName;
  final String? photoPath;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.mobile,
    required this.upiId,
    required this.bankName,
    this.photoPath,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'mobile': mobile,
      'upiId': upiId,
      'bankName': bankName,
      'photoPath': photoPath,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      mobile: map['mobile'] ?? '',
      upiId: map['upiId'] ?? '',
      bankName: map['bankName'] ?? '',
      photoPath: map['photoPath'],
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  UserProfile copyWith({
    String? name,
    String? mobile,
    String? upiId,
    String? bankName,
    String? photoPath,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      upiId: upiId ?? this.upiId,
      bankName: bankName ?? this.bankName,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt,
    );
  }
}
