import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import 'status_badge.dart';
import '../screens/transaction_details_screen.dart';

class TransactionTile extends StatelessWidget {
  final FastPayTransaction transaction;

  const TransactionTile({Key? key, required this.transaction}) : super(key: key);

  IconData _getCategoryIcon() {
    switch (transaction.type) {
      case TransactionType.qr:
        return Icons.qr_code_scanner_rounded;
      case TransactionType.recharge:
        return Icons.phone_android_rounded;
      case TransactionType.electricity:
        return Icons.electric_bolt_rounded;
      case TransactionType.loan:
        return Icons.account_balance_rounded;
      case TransactionType.directUpi:
        return Icons.arrow_outward_rounded;
    }
  }

  Color _getCategoryColor() {
    switch (transaction.type) {
      case TransactionType.qr:
        return const Color(0xFF1565C0);
      case TransactionType.recharge:
        return const Color(0xFF00897B);
      case TransactionType.electricity:
        return const Color(0xFFE65100);
      case TransactionType.loan:
        return const Color(0xFF6A1B9A);
      case TransactionType.directUpi:
        return const Color(0xFF2E7D32);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final timeFormat = DateFormat('hh:mm a, dd MMM');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => TransactionDetailsScreen(transactionId: transaction.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Category Icon Avatar
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _getCategoryColor().withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_getCategoryIcon(), color: _getCategoryColor(), size: 22),
              ),
              const SizedBox(width: 12),

              // Payee details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.payeeName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF212121),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      timeFormat.format(transaction.createdAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),

              // Amount & Status Badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currency.format(transaction.amount),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: transaction.status == TransactionStatus.failed ||
                              transaction.status == TransactionStatus.cancelled
                          ? Colors.grey.shade600
                          : const Color(0xFF212121),
                      decoration: transaction.status == TransactionStatus.cancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  StatusBadge(status: transaction.status, compact: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
