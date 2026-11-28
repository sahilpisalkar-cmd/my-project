import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/where_is_my_money_card.dart';
import 'home_screen.dart';
import 'confirm_payment_screen.dart';

class PaymentResultScreen extends StatelessWidget {
  final FastPayTransaction transaction;

  const PaymentResultScreen({Key? key, required this.transaction}) : super(key: key);

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied to clipboard'), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    final storage = Provider.of<StorageService>(context);

    // Styling based on transaction status
    Color primaryStatusColor;
    IconData statusIconData;
    String headline;
    String reassuranceSubtitle;

    switch (transaction.status) {
      case TransactionStatus.success:
        primaryStatusColor = AppColors.success;
        statusIconData = Icons.check_circle_rounded;
        headline = 'Payment Successful';
        reassuranceSubtitle = 'Money debited and credited to recipient';
        break;
      case TransactionStatus.failed:
        primaryStatusColor = AppColors.failed;
        statusIconData = Icons.cancel_rounded;
        headline = 'Payment Failed';
        reassuranceSubtitle = '🛡️ Your money was NOT deducted. It is safe.';
        break;
      case TransactionStatus.pending:
      case TransactionStatus.initiated:
        primaryStatusColor = const Color(0xFFF9A825);
        statusIconData = Icons.access_time_filled_rounded;
        headline = 'Payment Processing';
        reassuranceSubtitle = 'Placed on hold until bank responds';
        break;
      case TransactionStatus.failedAmountDeducted:
        primaryStatusColor = const Color(0xFFC2185B);
        statusIconData = Icons.sync_problem_rounded;
        headline = 'Refund in Progress';
        reassuranceSubtitle = 'Money was debited. Auto-refund within 3–5 working days.';
        break;
      case TransactionStatus.cancelled:
        primaryStatusColor = AppColors.cancelled;
        statusIconData = Icons.do_not_disturb_on_rounded;
        headline = 'Payment Cancelled';
        reassuranceSubtitle = 'You backed out before approving. No money deducted.';
        break;
    }

    return WillPopScope(
      onWillPop: () async {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (ctx) => const HomeScreen()),
          (route) => false,
        );
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.share_outlined),
              tooltip: 'Share Receipt',
              onPressed: () {
                _copyToClipboard(
                  context,
                  'FastPay Status: $headline\nPayee: ${transaction.payeeName}\nAmount: ${currency.format(transaction.amount)}\nRef: ${transaction.approvalRefNo ?? transaction.id}',
                  'Transaction details',
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 6),

                // Animated status icon with pulse ring
                Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: primaryStatusColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: primaryStatusColor.withOpacity(0.3), width: 2),
                  ),
                  child: Center(
                    child: Icon(statusIconData, size: 56, color: primaryStatusColor),
                  ),
                ),
                const SizedBox(height: 14),

                // Headline
                Text(
                  headline,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: primaryStatusColor,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),

                // Immediate Reassurance sub-headline
                Text(
                  reassuranceSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: transaction.status == TransactionStatus.failed
                        ? const Color(0xFFC62828)
                        : Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 12),

                // Amount
                Text(
                  currency.format(transaction.amount),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: transaction.status == TransactionStatus.failed
                        ? Colors.grey.shade800
                        : const Color(0xFF212121),
                    letterSpacing: -0.5,
                    decoration: transaction.status == TransactionStatus.cancelled
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 6),

                // Payee info
                Text(
                  'To ${transaction.payeeName} (${transaction.payeeUpiId})',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateFormat.format(transaction.createdAt),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),

                const SizedBox(height: 20),

                // Core Reassurance Card: "Where is my money?"
                WhereIsMyMoneyCard(transaction: transaction),

                const SizedBox(height: 16),

                // Balance & Transaction Details Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      // Balance state
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Your Available Bank Balance',
                            style: TextStyle(fontSize: 13, color: Color(0xFF616161)),
                          ),
                          Text(
                            currency.format(storage.calculateAvailableBalance()),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF212121),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Deduction Amount',
                            style: TextStyle(fontSize: 12, color: Color(0xFF757575)),
                          ),
                          Text(
                            transaction.status == TransactionStatus.success
                                ? '-${currency.format(transaction.amount)}'
                                : '₹0.00 (Unchanged)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: transaction.status == TransactionStatus.success
                                  ? AppColors.failed
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1),
                      ),

                      // UPI Txn ID / Ref No
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'UPI Ref Number',
                            style: TextStyle(fontSize: 13, color: Color(0xFF616161)),
                          ),
                          Row(
                            children: [
                              Text(
                                transaction.approvalRefNo ?? transaction.upiTxnId ?? 'FP-FAILED',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'monospace',
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () => _copyToClipboard(
                                  context,
                                  transaction.approvalRefNo ?? transaction.upiTxnId ?? '',
                                  'Reference ID',
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.copy_rounded, size: 14, color: AppColors.primaryBlue),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      if (transaction.failureReason != null && transaction.failureReason!.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(height: 1),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Reason',
                              style: TextStyle(fontSize: 13, color: Color(0xFF616161)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                transaction.failureReason!,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.failed,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Primary & Secondary Actions
                if (transaction.status == TransactionStatus.failed) ...[
                  // Prominent Retry Button for Failed Payments (PRD FR-TH-4 / 7.4)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Retry Payment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => ConfirmPaymentScreen(
                            payeeName: transaction.payeeName,
                            payeeUpiId: transaction.payeeUpiId,
                            defaultAmount: transaction.amount,
                            defaultNote: transaction.note,
                            transactionType: transaction.type,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                if (transaction.status == TransactionStatus.success) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.group_add_rounded),
                    label: const Text('Split this Bill with Friends', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    onPressed: () {
                      _showSplitBillDialog(context, currency);
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                if (transaction.status == TransactionStatus.pending) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF9A825),
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Check Status with Bank', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    onPressed: () {
                      _showPendingResolutionModal(context, storage);
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                      (route) => false,
                    );
                  },
                  child: const Text('Done / Back to Home', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Support ticket created. Reference logged.')),
                    );
                  },
                  child: const Text('Report an Issue / Need Help?'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPendingResolutionModal(BuildContext context, StorageService storage) {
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
              'Pending Payment Resolution',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'If your bank has debited or reversed the money, you can update FastPay\'s balance tracking here:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.check_circle_outline, color: AppColors.success),
              title: const Text('Bank debited successfully'),
              subtitle: const Text('Finalize debit in FastPay balance'),
              onTap: () async {
                await storage.resolvePendingTransaction(
                  transactionId: transaction.id,
                  resolvedStatus: TransactionStatus.success,
                );
                Navigator.pop(ctx);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (c) => const HomeScreen()),
                  (r) => false,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel_outlined, color: AppColors.failed),
              title: const Text('Payment failed / Money safe in bank'),
              subtitle: const Text('Release on-hold amount back to available balance'),
              onTap: () async {
                await storage.resolvePendingTransaction(
                  transactionId: transaction.id,
                  resolvedStatus: TransactionStatus.failed,
                );
                Navigator.pop(ctx);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (c) => const HomeScreen()),
                  (r) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSplitBillDialog(BuildContext context, NumberFormat currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _SplitBillSheet(
        transaction: transaction,
        currency: currency,
      ),
    );
  }
}

class _SplitBillSheet extends StatefulWidget {
  final FastPayTransaction transaction;
  final NumberFormat currency;

  const _SplitBillSheet({Key? key, required this.transaction, required this.currency}) : super(key: key);

  @override
  State<_SplitBillSheet> createState() => _SplitBillSheetState();
}

class _SplitBillSheetState extends State<_SplitBillSheet> {
  final List<Map<String, String>> _contacts = [
    {'name': 'Rahul Sharma', 'phone': '9820123456', 'upi': 'rahul@okhdfcbank'},
    {'name': 'Priya Patel', 'phone': '9876543211', 'upi': 'priya@paytm'},
    {'name': 'Sneha Verma', 'phone': '9811223344', 'upi': 'sneha@icici'},
    {'name': 'Amit Kumar', 'phone': '9899001122', 'upi': 'amit@upi'},
  ];

  final Set<String> _selectedUpi = {};
  final TextEditingController _customInputController = TextEditingController();
  bool _requestsSent = false;

  @override
  Widget build(BuildContext context) {
    final totalPeople = _selectedUpi.length + 1; // friends + you
    final perPerson = widget.transaction.amount / totalPeople;

    if (_requestsSent) {
      return Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 60),
            const SizedBox(height: 12),
            const Text('Payment Requests Sent!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              '${_selectedUpi.length} requests sent for ${widget.currency.format(perPerson)} each.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.group_rounded, color: Color(0xFF4F46E5), size: 24),
                  SizedBox(width: 8),
                  Text('Split Bill with Friends', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Total: ${widget.currency.format(widget.transaction.amount)} • Each: ${widget.currency.format(perPerson)} ($totalPeople people)',
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          const Text('Select from Contacts / Group:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _contacts.map((c) {
              final isSel = _selectedUpi.contains(c['upi']);
              return FilterChip(
                selected: isSel,
                label: Text(c['name']!),
                selectedColor: const Color(0xFFEEF2FF),
                checkmarkColor: const Color(0xFF4F46E5),
                labelStyle: TextStyle(
                  color: isSel ? const Color(0xFF4F46E5) : Colors.black87,
                  fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (val) {
                  setState(() {
                    if (val) _selectedUpi.add(c['upi']!);
                    else _selectedUpi.remove(c['upi']);
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Text('Or Add Phone Number / UPI ID:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customInputController,
                  decoration: InputDecoration(
                    hintText: '10-digit Phone or name@upi',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  final text = _customInputController.text.trim();
                  if (text.isNotEmpty) {
                    final upi = text.contains('@') ? text : '$text@upi';
                    setState(() {
                      _contacts.add({'name': 'Friend (${text.length > 4 ? text.substring(text.length - 4) : text})', 'phone': text, 'upi': upi});
                      _selectedUpi.add(upi);
                      _customInputController.clear();
                    });
                  }
                },
                child: const Text('Add', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.send_rounded, color: Colors.white),
            label: Text(
              _selectedUpi.isEmpty ? 'Select Friends to Split' : 'Send Payment Requests (${_selectedUpi.length})',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
            onPressed: _selectedUpi.isEmpty
                ? null
                : () {
                    setState(() => _requestsSent = true);
                  },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
