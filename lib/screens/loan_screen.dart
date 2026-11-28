import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/biller.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'confirm_payment_screen.dart';

class LoanScreen extends StatefulWidget {
  const LoanScreen({Key? key}) : super(key: key);

  @override
  State<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends State<LoanScreen> {
  final _loanAcctController = TextEditingController();
  final _amountController = TextEditingController(text: '8500');
  String _selectedLender = 'HDFC Bank Loans';
  int _dueDay = 5;

  final List<String> _lenders = [
    'HDFC Bank Loans',
    'Bajaj Finance / Finserv',
    'SBI Home & Car Loans',
    'Tata Capital',
    'Muthoot Finance',
    'ICICI Home Finance',
    'Shriram Finance',
  ];

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final savedLoans = storage.billers.where((b) => b.category == 'loan').toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Loan EMI Payment'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Saved Loan Accounts
            if (savedLoans.isNotEmpty) ...[
              const Text('Saved Loan Profiles', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 8),
              ...savedLoans.map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.account_balance_rounded, color: Color(0xFF6A1B9A)),
                      title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Acct: ${b.accountNumber} • Due Day: ${b.dueDay ?? 5}th'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                      onTap: () {
                        _loanAcctController.text = b.accountNumber;
                      },
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            // Lender Selection
            const Text('Financial Institution / Lender', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _selectedLender,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.business_rounded)),
              items: _lenders.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedLender = v);
              },
            ),
            const SizedBox(height: 16),

            // Loan Account Number
            const Text('Loan Account / LAN Number', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _loanAcctController,
              decoration: const InputDecoration(
                hintText: 'e.g. LN-98402941-X',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 16),

            // EMI Amount
            const Text('Monthly EMI Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                prefixText: '₹ ',
                hintText: 'Enter monthly installment',
              ),
            ),
            const SizedBox(height: 16),

            // Monthly Due Day Reminder
            const Text('EMI Due Date of Month', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              value: _dueDay,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.event_repeat_rounded)),
              items: [1, 5, 10, 15, 20, 25, 28].map((d) {
                return DropdownMenuItem(value: d, child: Text('Every ${d}th of the month'));
              }).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _dueDay = v);
              },
            ),
            const SizedBox(height: 32),

            // Pay Button
            ElevatedButton(
              onPressed: () {
                final acct = _loanAcctController.text.trim();
                final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;

                if (acct.isEmpty || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter valid loan details'), backgroundColor: AppColors.failed),
                  );
                  return;
                }

                // Save loan profile with due day (FR-LN-2)
                storage.saveBiller(
                  Biller(
                    id: 'b_${DateTime.now().millisecondsSinceEpoch}',
                    category: 'loan',
                    name: '$_selectedLender ($acct)',
                    upiId: '${_selectedLender.split(' ').first.toLowerCase()}loan@upi',
                    accountNumber: acct,
                    dueDay: _dueDay,
                    savedAt: DateTime.now(),
                  ),
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ConfirmPaymentScreen(
                      payeeName: _selectedLender,
                      payeeUpiId: '${_selectedLender.split(' ').first.toLowerCase()}loan@upi',
                      defaultAmount: amount,
                      defaultNote: 'EMI for Acct $acct',
                      transactionType: TransactionType.loan,
                    ),
                  ),
                );
              },
              child: const Text('Proceed to Pay EMI'),
            ),
          ],
        ),
      ),
    );
  }
}
