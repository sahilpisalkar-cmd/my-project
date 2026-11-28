class Biller {
  final String id;
  final String category; // 'recharge', 'electricity', 'loan', 'contact'
  final String name;
  final String upiId;
  final String accountNumber; // consumer number or mobile or loan account
  final int? dueDay;
  final DateTime savedAt;

  Biller({
    required this.id,
    required this.category,
    required this.name,
    required this.upiId,
    required this.accountNumber,
    this.dueDay,
    required this.savedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'name': name,
      'upiId': upiId,
      'accountNumber': accountNumber,
      'dueDay': dueDay,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  factory Biller.fromMap(Map<String, dynamic> map) {
    return Biller(
      id: map['id'] ?? '',
      category: map['category'] ?? 'contact',
      name: map['name'] ?? '',
      upiId: map['upiId'] ?? '',
      accountNumber: map['accountNumber'] ?? '',
      dueDay: map['dueDay'],
      savedAt: DateTime.tryParse(map['savedAt'] ?? '') ?? DateTime.now(),
    );
  }
}
