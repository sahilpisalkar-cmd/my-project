import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/biller.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'confirm_payment_screen.dart';

class ElectricityScreen extends StatefulWidget {
  const ElectricityScreen({Key? key}) : super(key: key);

  @override
  State<ElectricityScreen> createState() => _ElectricityScreenState();
}

class _ElectricityScreenState extends State<ElectricityScreen> {
  final _consumerNoController = TextEditingController();
  final _amountController = TextEditingController(text: '1450');
  String _selectedProvider = 'MSEDCL (Maharashtra)';

  final List<String> _providers = [
    'MSEDCL (Maharashtra)',
    'Adani Electricity Mumbai',
    'Tata Power (Mumbai/Delhi)',
    'BESCOM (Bengaluru)',
    'BSES Rajdhani (Delhi)',
    'BSES Yamuna (Delhi)',
    'TANGEDCO (Tamil Nadu)',
    'Torrent Power',
  ];

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final savedBillers = storage.billers.where((b) => b.category == 'electricity').toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Electricity Bill Payment'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Saved Billers (FR-EB-2)
            if (savedBillers.isNotEmpty) ...[
              const Text('Saved Electricity Connections', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 8),
              ...savedBillers.map((b) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.bolt_rounded, color: Color(0xFFE65100)),
                      title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Consumer No: ${b.accountNumber}'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                      onTap: () {
                        _consumerNoController.text = b.accountNumber;
                      },
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            // Electricity Provider (FR-EB-1)
            const Text('Electricity Board / Provider', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _selectedProvider,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.apartment_rounded)),
              items: _providers.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedProvider = v);
              },
            ),
            const SizedBox(height: 16),

            // Consumer Number (FR-EB-1)
            const Text('Consumer / Account Number', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _consumerNoController,
              decoration: const InputDecoration(
                hintText: 'e.g. 028650019234',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
            ),
            const SizedBox(height: 16),

            // Bill Amount (FR-EB-1: User entered)
            const Text('Bill Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                prefixText: '₹ ',
                hintText: 'Enter amount to pay',
                helperText: 'Enter bill amount as printed on your monthly bill statement.',
              ),
            ),
            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton(
              onPressed: () {
                final cNo = _consumerNoController.text.trim();
                final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;

                if (cNo.isEmpty || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter consumer number and valid amount'), backgroundColor: AppColors.failed),
                  );
                  return;
                }

                // Save to billers
                storage.saveBiller(
                  Biller(
                    id: 'b_${DateTime.now().millisecondsSinceEpoch}',
                    category: 'electricity',
                    name: '$_selectedProvider ($cNo)',
                    upiId: '${_selectedProvider.split(' ').first.toLowerCase()}@sbi',
                    accountNumber: cNo,
                    savedAt: DateTime.now(),
                  ),
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ConfirmPaymentScreen(
                      payeeName: _selectedProvider,
                      payeeUpiId: '${_selectedProvider.split(' ').first.toLowerCase()}@sbi',
                      defaultAmount: amount,
                      defaultNote: 'Electricity Bill Cons: $cNo',
                      transactionType: TransactionType.electricity,
                    ),
                  ),
                );
              },
              child: const Text('Proceed to Pay Bill'),
            ),
          ],
        ),
      ),
    );
  }
}
