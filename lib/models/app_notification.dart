class AppNotification {
  final String id;
  final String title;
  final String body;
  final String? transactionId;
  final bool isRead;
  final DateTime createdAt;
  final String type; // 'payment', 'pending_reminder', 'bill_due', 'refund'

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.transactionId,
    this.isRead = false,
    required this.createdAt,
    this.type = 'payment',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'transactionId': transactionId,
      'isRead': isRead ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'type': type,
    };
  }

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      transactionId: map['transactionId'],
      isRead: map['isRead'] == 1 || map['isRead'] == true,
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      type: map['type'] ?? 'payment',
    );
  }

  AppNotification copyWith({
    bool? isRead,
  }) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      transactionId: transactionId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      type: type,
    );
  }
}
