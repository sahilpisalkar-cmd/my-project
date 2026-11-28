enum LedgerEntryType {
  debit,
  hold,
  release,
  manualAdjust,
  credit,
}

class LedgerEntry {
  final String id;
  final String? transactionId;
  final LedgerEntryType entryType;
  final double amount;
  final double runningBalance;
  final DateTime timestamp;
  final String? description;

  LedgerEntry({
    required this.id,
    this.transactionId,
    required this.entryType,
    required this.amount,
    required this.runningBalance,
    required this.timestamp,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transactionId': transactionId,
      'entryType': entryType.name,
      'amount': amount,
      'runningBalance': runningBalance,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
    };
  }

  factory LedgerEntry.fromMap(Map<String, dynamic> map) {
    return LedgerEntry(
      id: map['id'] ?? '',
      transactionId: map['transactionId'],
      entryType: LedgerEntryType.values.firstWhere(
        (e) => e.name == map['entryType'],
        orElse: () => LedgerEntryType.debit,
      ),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      runningBalance: (map['runningBalance'] as num?)?.toDouble() ?? 0.0,
      timestamp: DateTime.tryParse(map['timestamp'] ?? '') ?? DateTime.now(),
      description: map['description'],
    );
  }
}
