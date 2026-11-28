import 'package:flutter/material.dart';
import '../models/transaction.dart';

class StatusBadge extends StatelessWidget {
  final TransactionStatus status;
  final bool compact;

  const StatusBadge({
    Key? key,
    required this.status,
    this.compact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    String text;
    Color color;
    Color bgColor;
    IconData icon;

    switch (status) {
      case TransactionStatus.success:
        text = 'Success';
        color = const Color(0xFF2E7D32);
        bgColor = const Color(0xFFE8F5E9);
        icon = Icons.check_circle_rounded;
        break;
      case TransactionStatus.failed:
        text = 'Failed';
        color = const Color(0xFFD32F2F);
        bgColor = const Color(0xFFFFEBEE);
        icon = Icons.cancel_rounded;
        break;
      case TransactionStatus.pending:
      case TransactionStatus.initiated:
        text = 'Pending';
        color = const Color(0xFFE65100);
        bgColor = const Color(0xFFFFF3E0);
        icon = Icons.access_time_filled_rounded;
        break;
      case TransactionStatus.failedAmountDeducted:
        text = 'Refund in Progress';
        color = const Color(0xFFC2185B);
        bgColor = const Color(0xFFFCE4EC);
        icon = Icons.sync_problem_rounded;
        break;
      case TransactionStatus.cancelled:
        text = 'Cancelled';
        color = const Color(0xFF616161);
        bgColor = const Color(0xFFEEEEEE);
        icon = Icons.do_not_disturb_on_rounded;
        break;
    }

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
