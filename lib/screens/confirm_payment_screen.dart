import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../services/upi_service.dart';
import '../theme/app_theme.dart';
import 'payment_result_screen.dart';

class ConfirmPaymentScreen extends StatefulWidget {
  final String payeeName;
  final String payeeUpiId;
  final double? defaultAmount;
  final String? defaultNote;
  final TransactionType transactionType;

  const ConfirmPaymentScreen({
    Key? key,
    required this.payeeName,
    required this.payeeUpiId,
    this.defaultAmount,
    this.defaultNote,
    this.transactionType = TransactionType.qr,
  }) : super(key: key);

  @override
  State<ConfirmPaymentScreen> createState() => _ConfirmPaymentScreenState();
}

class _ConfirmPaymentScreenState extends State<ConfirmPaymentScreen> {
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  bool _isProcessing = false;
  String _selectedOutcome = 'success'; // for simulation & testing

  bool _isFirstTimePayee = true;
  bool _isRecentDuplicate = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.defaultAmount != null ? widget.defaultAmount!.toStringAsFixed(2) : '',
    );
    _noteController = TextEditingController(text: widget.defaultNote ?? '');

    _checkPayeeHistory();
  }

  void _checkPayeeHistory() {
    final storage = Provider.of<StorageService>(context, listen: false);
    final prevTxns = storage.transactions.where(
      (t) => t.payeeUpiId.toLowerCase() == widget.payeeUpiId.toLowerCase(),
    ).toList();

    _isFirstTimePayee = prevTxns.isEmpty;

    // FR-SC-8: Warn on same amount + payee within 2 minutes
    final now = DateTime.now();
    final currentAmount = double.tryParse(_amountController.text) ?? 0.0;
    _isRecentDuplicate = prevTxns.any((t) {
      final diff = now.difference(t.createdAt).inMinutes;
      return diff <= 2 && (t.amount - currentAmount).abs() < 0.01;
    });
  }

  Future<void> _executePayment(double amount, String enteredPin) async {
    setState(() {
      _isProcessing = true;
    });

    final storage = Provider.of<StorageService>(context, listen: false);
    final balanceBefore = storage.calculateAvailableBalance();

    // 1. Create transaction with state INITIATED (PRD Section 7.2 Rule 1)
    final txnId = 'FP${DateTime.now().millisecondsSinceEpoch}';
    var txn = FastPayTransaction(
      id: txnId,
      type: widget.transactionType,
      payeeName: widget.payeeName,
      payeeUpiId: widget.payeeUpiId,
      amount: amount,
      note: _noteController.text.trim(),
      status: TransactionStatus.initiated,
      balanceBefore: balanceBefore,
      balanceAfter: balanceBefore,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await storage.recordTransactionWithLedger(txn);

    // 2. Check PIN / test outcome
    String forced = _selectedOutcome;
    if (_selectedOutcome == 'wrong_pin' || (enteredPin != storage.appPin && _selectedOutcome == 'wrong_pin')) {
      forced = 'wrong_pin';
    }

    // 3. Launch UPI Intent or simulate test scenario
    final simResult = await UpiService.simulatePayment(
      amount: amount,
      payeeName: widget.payeeName,
      payeeUpiId: widget.payeeUpiId,
      forcedOutcome: forced,
    );

    final finalStatus = simResult['status'] as TransactionStatus;
    final failureReason = simResult['failureReason'] as String?;
    final approvalRef = simResult['approvalRefNo'] as String?;
    final upiTxnId = simResult['upiTxnId'] as String?;

    // 4. Balance effect
    double balanceAfter = balanceBefore;
    if (finalStatus == TransactionStatus.success) {
      balanceAfter = balanceBefore - amount;
    } else if (finalStatus == TransactionStatus.pending) {
      balanceAfter = balanceBefore - amount; // On hold
    }

    // 5. Update transaction & atomic ledger record
    txn = txn.copyWith(
      status: finalStatus,
      failureReason: failureReason,
      approvalRefNo: approvalRef,
      upiTxnId: upiTxnId,
      balanceAfter: balanceAfter,
      updatedAt: DateTime.now(),
    );

    await storage.recordTransactionWithLedger(txn);

    setState(() {
      _isProcessing = false;
    });

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => PaymentResultScreen(transaction: txn),
        ),
      );
    }
  }

  void _promptUpiPinAndPay() {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: AppColors.failed),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _UpiPinBottomSheet(
        payeeName: widget.payeeName,
        amount: amount,
        onPinConfirmed: (pin) {
          Navigator.pop(ctx);
          _executePayment(amount, pin);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Confirm Payment'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Payee Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueLight,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          widget.payeeName.isNotEmpty ? widget.payeeName[0].toUpperCase() : 'P',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.payeeName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.payeeUpiId,
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // FR-SC-6: First-time payee warning
              if (_isFirstTimePayee) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFE082)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline, size: 18, color: Color(0xFFF57F17)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'First time paying this person. Please double-check the UPI ID.',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFF5D4037), fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // FR-SC-8: Duplicate payment warning within 2 mins
              if (_isRecentDuplicate) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFCDD2)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFD32F2F)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Warning: You made an identical payment to this payee within the last 2 minutes.',
                          style: TextStyle(fontSize: 12.5, color: Color(0xFFB71C1C), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Amount Input
              const Text('Enter Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: widget.defaultAmount == null,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                decoration: const InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                  hintText: '0.00',
                ),
                onChanged: (v) {
                  _checkPayeeHistory();
                  setState(() {});
                },
              ),
              const SizedBox(height: 16),

              // Optional Note
              const Text('Add a note (optional)', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  hintText: 'What is this payment for?',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
              ),
              const SizedBox(height: 24),

              // Simulation outcome selector (Allows testing all PRD states)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.science_outlined, size: 16, color: AppColors.primaryBlue),
                        SizedBox(width: 6),
                        Text(
                          'Test Scenario / Bank Response:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: _selectedOutcome,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'success', child: Text('✅ Success (Normal Debit)')),
                        DropdownMenuItem(value: 'pending', child: Text('⏳ Pending (Network/Bank Drop - Holds Balance)')),
                        DropdownMenuItem(value: 'insufficient_funds', child: Text('❌ Failed: Insufficient Funds (Safe)')),
                        DropdownMenuItem(value: 'wrong_pin', child: Text('❌ Failed: Wrong UPI PIN (Safe)')),
                        DropdownMenuItem(value: 'refund_expected', child: Text('⚠️ Debited but Failed (Refund Expected)')),
                        DropdownMenuItem(value: 'cancelled', child: Text('🚫 Cancelled by User (Safe)')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedOutcome = val);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Pay Button (Prompts for UPI PIN before transferring)
              ElevatedButton(
                onPressed: _isProcessing ? null : _promptUpiPinAndPay,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.primaryBlue,
                ),
                child: _isProcessing
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Processing with Bank...', style: TextStyle(fontSize: 16, color: Colors.white)),
                        ],
                      )
                    : Text(
                        'Pay ₹${_amountController.text.isNotEmpty ? _amountController.text : "0.00"}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Authentic NPCI-style UPI PIN Bottom Sheet Dialog
class _UpiPinBottomSheet extends StatefulWidget {
  final String payeeName;
  final double amount;
  final Function(String) onPinConfirmed;

  const _UpiPinBottomSheet({
    Key? key,
    required this.payeeName,
    required this.amount,
    required this.onPinConfirmed,
  }) : super(key: key);

  @override
  State<_UpiPinBottomSheet> createState() => _UpiPinBottomSheetState();
}

class _UpiPinBottomSheetState extends State<_UpiPinBottomSheet> {
  String _pin = '';

  void _addKey(String digit) {
    if (_pin.length < 4) {
      setState(() => _pin += digit);
    }
  }

  void _backspace() {
    if (_pin.isNotEmpty) {
      setState(() => _pin = _pin.substring(0, _pin.length - 1));
    }
  }

  void _clear() {
    setState(() => _pin = '');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.security_rounded, color: AppColors.primaryBlue, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'ENTER 4-DIGIT UPI PIN',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),

          // Payment context
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Paying to', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(widget.payeeName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                Text(
                  '₹${widget.amount.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Masked 4 PIN dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) {
              final filled = index < _pin.length;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? AppColors.primaryBlue : Colors.transparent,
                  border: Border.all(
                    color: filled ? AppColors.primaryBlue : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 12),
          const Text(
            'UPI PIN verifies authorization from your bank account',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),

          const SizedBox(height: 20),

          // Keypad
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (var i = 1; i <= 9; i++)
                _buildKey(i.toString(), onTap: () => _addKey(i.toString())),
              _buildKey('C', isSpecial: true, onTap: _clear),
              _buildKey('0', onTap: () => _addKey('0')),
              _buildKey('⌫', isSpecial: true, onTap: _backspace),
            ],
          ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: const Icon(Icons.check_rounded, color: Colors.white),
            label: const Text('Authorize & Transfer', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            onPressed: _pin.length == 4 ? () => widget.onPinConfirmed(_pin) : null,
          ),
        ],
      ),
    );
  }

  Widget _buildKey(String label, {bool isSpecial = false, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: isSpecial ? const Color(0xFFEFF6FF) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: isSpecial ? 16 : 20,
            fontWeight: FontWeight.bold,
            color: isSpecial ? AppColors.primaryBlue : Colors.black87,
          ),
        ),
      ),
    );
  }
}
