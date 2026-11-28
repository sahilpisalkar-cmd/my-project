import 'package:flutter/material.dart';
import '../models/transaction.dart';
import 'storage_service.dart';

class RecoveryService {
  /// Checks if there is any interrupted or unresolved payment from previous session
  static FastPayTransaction? checkUnresolvedPayments(StorageService storage) {
    for (var txn in storage.transactions) {
      if (txn.status == TransactionStatus.initiated ||
          txn.status == TransactionStatus.pending) {
        return txn;
      }
    }
    return null;
  }

  /// Displays the recovery modal as required by PRD Section 9.4
  static Future<void> showRecoveryDialog({
    required BuildContext context,
    required FastPayTransaction transaction,
    required StorageService storage,
    required VoidCallback onResolved,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFF9A825), size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Payment Recovery',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'We couldn\'t confirm your last payment of ₹${transaction.amount.toStringAsFixed(2)} to ${transaction.payeeName}.',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFE082)),
                ),
                child: const Text(
                  'What happened? If money was deducted, select Success. If it failed or was cancelled, select Failed to release your balance hold.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF5D4037)),
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () async {
                await storage.resolvePendingTransaction(
                  transactionId: transaction.id,
                  resolvedStatus: TransactionStatus.failed,
                );
                Navigator.of(ctx).pop();
                onResolved();
              },
              child: const Text(
                'Failed / Cancelled',
                style: TextStyle(color: Color(0xFFD32F2F), fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                await storage.resolvePendingTransaction(
                  transactionId: transaction.id,
                  resolvedStatus: TransactionStatus.success,
                );
                Navigator.of(ctx).pop();
                onResolved();
              },
              child: const Text('Mark as Successful'),
            ),
          ],
        );
      },
    );
  }
}
