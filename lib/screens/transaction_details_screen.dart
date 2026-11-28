import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/where_is_my_money_card.dart';

class TransactionDetailsScreen extends StatelessWidget {
  final String transactionId;

  const TransactionDetailsScreen({Key? key, required this.transactionId}) : super(key: key);

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final txn = storage.transactions.firstWhere(
      (t) => t.id == transactionId,
      orElse: () => FastPayTransaction(
        id: '',
        type: TransactionType.qr,
        payeeName: 'Unknown',
        payeeUpiId: '',
        amount: 0,
        status: TransactionStatus.failed,
        balanceBefore: 0,
        balanceAfter: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );

    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm:ss a');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Transaction Details'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Receipt shared')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  StatusBadge(status: txn.status),
                  const SizedBox(height: 12),
                  Text(
                    currency.format(txn.amount),
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Paid to ${txn.payeeName}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    txn.payeeUpiId,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Where is my money? card
            WhereIsMyMoneyCard(transaction: txn),
            const SizedBox(height: 24),

            // Status Timeline (PRD FR-TH-4: Initiated -> Processing -> Final)
            const Text(
              'Status Timeline',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildTimeline(txn),
            const SizedBox(height: 24),

            // Balance Impact Card (PRD FR-TH-4)
            const Text(
              'Balance Impact',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Balance Before', currency.format(txn.balanceBefore)),
                  const Divider(height: 16),
                  _buildDetailRow(
                    'Status Effect',
                    txn.status == TransactionStatus.success
                        ? '-${currency.format(txn.amount)} (Debited)'
                        : txn.status == TransactionStatus.pending
                            ? '${currency.format(txn.amount)} (On Hold)'
                            : '₹0.00 (No deduction)',
                    valueColor: txn.status == TransactionStatus.success
                        ? AppColors.failed
                        : txn.status == TransactionStatus.pending
                            ? const Color(0xFFF9A825)
                            : AppColors.success,
                  ),
                  const Divider(height: 16),
                  _buildDetailRow(
                    'Balance After',
                    currency.format(txn.balanceAfter),
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Transaction Details List
            const Text(
              'Technical Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Transaction ID', txn.id, canCopy: true, context: context),
                  const Divider(height: 16),
                  _buildDetailRow(
                    'UPI Reference No',
                    txn.approvalRefNo ?? txn.upiTxnId ?? 'Pending',
                    canCopy: txn.approvalRefNo != null,
                    context: context,
                  ),
                  const Divider(height: 16),
                  _buildDetailRow('Category', txn.type.name.toUpperCase()),
                  const Divider(height: 16),
                  _buildDetailRow('Date & Time', dateFormat.format(txn.createdAt)),
                  if (txn.note.isNotEmpty) ...[
                    const Divider(height: 16),
                    _buildDetailRow('Note', txn.note),
                  ],
                  if (txn.failureReason != null) ...[
                    const Divider(height: 16),
                    _buildDetailRow('Failure Reason', txn.failureReason!, valueColor: AppColors.failed),
                  ],
                  const Divider(height: 16),
                  _buildDetailRow('Resolution Method', txn.resolvedBy.toUpperCase()),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Pending Resolution Button (FR-TH-5)
            if (txn.status == TransactionStatus.pending) ...[
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF9A825),
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Resolve / Change Status', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => _showResolveSheet(context, storage, txn),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline(FastPayTransaction txn) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildTimelineStep(
            title: '1. Initiated in FastPay',
            subtitle: 'Payment request started and locked',
            isDone: true,
            isCurrent: false,
          ),
          const SizedBox(height: 12),
          _buildTimelineStep(
            title: '2. UPI Intent Handshake',
            subtitle: 'Launched UPI app / bank intent verification',
            isDone: true,
            isCurrent: txn.status == TransactionStatus.pending,
          ),
          const SizedBox(height: 12),
          _buildTimelineStep(
            title: '3. Final Bank Settlement',
            subtitle: txn.status == TransactionStatus.success
                ? 'Confirmed Success. Money transferred.'
                : txn.status == TransactionStatus.pending
                    ? 'Awaiting response from bank network.'
                    : 'Failed or Cancelled. Money safe.',
            isDone: txn.status != TransactionStatus.pending && txn.status != TransactionStatus.initiated,
            isCurrent: txn.status != TransactionStatus.pending && txn.status != TransactionStatus.initiated,
            statusColor: txn.statusColor,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isDone,
    required bool isCurrent,
    Color? statusColor,
  }) {
    Color dotColor = isDone ? (statusColor ?? AppColors.success) : Colors.grey.shade400;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 2),
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
            border: isCurrent ? Border.all(color: dotColor.withOpacity(0.3), width: 4) : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool canCopy = false,
    bool isBold = false,
    Color? valueColor,
    BuildContext? context,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                    color: valueColor ?? const Color(0xFF212121),
                  ),
                ),
              ),
              if (canCopy && context != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _copyToClipboard(context, value, label),
                  child: const Icon(Icons.copy_rounded, size: 14, color: AppColors.primaryBlue),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showResolveSheet(BuildContext context, StorageService storage, FastPayTransaction txn) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manually Mark Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your official bank SMS or app. If money was deducted, confirm as Success. If not deducted, mark as Failed to release the balance hold.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.check_circle_outline, color: AppColors.success),
              title: const Text('Mark as Successful (Debit Confirmed)'),
              onTap: () async {
                await storage.resolvePendingTransaction(
                  transactionId: txn.id,
                  resolvedStatus: TransactionStatus.success,
                );
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel_outlined, color: AppColors.failed),
              title: const Text('Mark as Failed (Release Hold)'),
              onTap: () async {
                await storage.resolvePendingTransaction(
                  transactionId: txn.id,
                  resolvedStatus: TransactionStatus.failed,
                );
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}
