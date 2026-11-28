import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';

class WhereIsMyMoneyCard extends StatelessWidget {
  final FastPayTransaction transaction;

  const WhereIsMyMoneyCard({Key? key, required this.transaction}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color cardBorder;
    Color cardBg;
    Color iconColor;
    IconData icon;
    String title;
    String body;
    String subtext;

    switch (transaction.status) {
      case TransactionStatus.success:
        cardBorder = AppColors.success.withOpacity(0.3);
        cardBg = const Color(0xFFF1F8E9);
        iconColor = AppColors.success;
        icon = Icons.account_balance_wallet_rounded;
        title = "Money Successfully Transferred";
        body = "₹${transaction.amount.toStringAsFixed(2)} was debited from your bank account and credited to ${transaction.payeeName}.";
        subtext = "Your tracked balance has been reduced accordingly.";
        break;

      case TransactionStatus.failed:
        cardBorder = AppColors.failed.withOpacity(0.3);
        cardBg = const Color(0xFFFFEBEE);
        iconColor = AppColors.failed;
        icon = Icons.security_rounded;
        title = "Your Money Is Completely Safe";
        body = "No money was deducted from your bank account.";
        subtext = transaction.failureReason ?? "The transaction was rejected by UPI before any funds moved.";
        break;

      case TransactionStatus.pending:
        cardBorder = AppColors.pending.withOpacity(0.4);
        cardBg = const Color(0xFFFFF8E1);
        iconColor = const Color(0xFFE65100);
        icon = Icons.hourglass_top_rounded;
        title = "Money is Held on Wait";
        body = "₹${transaction.amount.toStringAsFixed(2)} is placed ON HOLD in your balance until the bank confirms.";
        subtext = "Please DO NOT pay again. We will notify you once the bank responds. If it fails, the hold will be released back to your available balance.";
        break;

      case TransactionStatus.failedAmountDeducted:
        cardBorder = const Color(0xFFE91E63).withOpacity(0.4);
        cardBg = const Color(0xFFFCE4EC);
        iconColor = const Color(0xFFC2185B);
        icon = Icons.autorenew_rounded;
        title = "Refund in Progress";
        body = "Money was debited from your account, but the recipient bank rejected the credit.";
        subtext = "Per NPCI & RBI guidelines, funds are automatically reversed to your bank account within 3–5 working days.";
        break;

      case TransactionStatus.cancelled:
        cardBorder = AppColors.cancelled.withOpacity(0.3);
        cardBg = const Color(0xFFF5F5F5);
        iconColor = AppColors.cancelled;
        icon = Icons.info_outline_rounded;
        title = "Payment Cancelled";
        body = "You cancelled the payment before entering your PIN.";
        subtext = "No money was deducted. Your balance remains unchanged.";
        break;

      case TransactionStatus.initiated:
        cardBorder = AppColors.primaryBlue.withOpacity(0.3);
        cardBg = const Color(0xFFE3F2FD);
        iconColor = AppColors.primaryBlue;
        icon = Icons.sync_rounded;
        title = "Payment Initiated";
        body = "Connecting with your bank/UPI app.";
        subtext = "Waiting for payment verification.";
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: cardBorder),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "Where is my money?",
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF424242)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF212121),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtext,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade800,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
