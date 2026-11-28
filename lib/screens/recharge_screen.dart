import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/biller.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'confirm_payment_screen.dart';

class RechargeScreen extends StatefulWidget {
  const RechargeScreen({Key? key}) : super(key: key);

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  final _mobileController = TextEditingController();
  final _amountController = TextEditingController(text: '299');
  String _selectedOperator = 'Jio';

  final List<String> _operators = ['Jio', 'Airtel', 'Vodafone Idea (Vi)', 'BSNL'];

  final List<Map<String, dynamic>> _popularPlans = [
    {'amount': '299', 'validity': '28 Days', 'data': '1.5 GB/Day', 'desc': 'Unlimited calls + 100 SMS/day'},
    {'amount': '349', 'validity': '28 Days', 'data': '2.0 GB/Day', 'desc': 'Unlimited calls + 5G Unlimited'},
    {'amount': '719', 'validity': '84 Days', 'data': '1.5 GB/Day', 'desc': 'Unlimited voice calls'},
    {'amount': '999', 'validity': '84 Days', 'data': '2.0 GB/Day', 'desc': 'Best value unlimited'},
  ];

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final savedNumbers = storage.billers.where((b) => b.category == 'recharge').toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Recharge Mobile'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Saved Numbers (FR-RC-3)
            if (savedNumbers.isNotEmpty) ...[
              const Text('Frequently Recharged', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: savedNumbers.length,
                  separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final b = savedNumbers[i];
                    return ActionChip(
                      avatar: const Icon(Icons.phone_iphone_rounded, size: 16, color: AppColors.primaryBlue),
                      label: Text('${b.name} (${b.accountNumber.substring(b.accountNumber.length - 4)})'),
                      onPressed: () {
                        setState(() {
                          _mobileController.text = b.accountNumber;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 10-digit mobile number (FR-RC-1)
            const Text('Mobile Number', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            TextField(
              controller: _mobileController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                prefixText: '+91 ',
                hintText: 'Enter 10-digit mobile number',
                prefixIcon: Icon(Icons.phone_android_rounded),
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),

            // Operator selector (FR-RC-1)
            const Text('Operator', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _selectedOperator,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.sim_card_rounded)),
              items: _operators.map((op) => DropdownMenuItem(value: op, child: Text(op))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedOperator = v);
              },
            ),
            const SizedBox(height: 20),

            // Popular Plans
            const Text('Select a Recharge Plan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            Column(
              children: _popularPlans.map((plan) {
                final isSelected = _amountController.text == plan['amount'];
                return InkWell(
                  onTap: () {
                    setState(() {
                      _amountController.text = plan['amount'];
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primaryBlueLight.withOpacity(0.4) : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.primaryBlue : AppColors.border,
                        width: isSelected ? 1.8 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('₹${plan['amount']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(plan['validity'], style: const TextStyle(fontSize: 11, color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${plan['data']} • ${plan['desc']}', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
                          ],
                        ),
                        Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: isSelected ? AppColors.primaryBlue : Colors.grey,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Proceed to Pay
            ElevatedButton(
              onPressed: () {
                final mobile = _mobileController.text.trim();
                if (mobile.length != 10) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid 10-digit number'), backgroundColor: AppColors.failed),
                  );
                  return;
                }

                final amount = double.tryParse(_amountController.text) ?? 299.0;

                // Save to billers
                storage.saveBiller(
                  Biller(
                    id: 'b_${DateTime.now().millisecondsSinceEpoch}',
                    category: 'recharge',
                    name: '$_selectedOperator ($mobile)',
                    upiId: '${_selectedOperator.toLowerCase().replaceAll(' ', '')}@upi',
                    accountNumber: mobile,
                    savedAt: DateTime.now(),
                  ),
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ConfirmPaymentScreen(
                      payeeName: '$_selectedOperator Recharge',
                      payeeUpiId: '${_selectedOperator.toLowerCase().replaceAll(' ', '')}@upi',
                      defaultAmount: amount,
                      defaultNote: 'Recharge for +91 $mobile',
                      transactionType: TransactionType.recharge,
                    ),
                  ),
                );
              },
              child: const Text('Proceed to Pay'),
            ),
          ],
        ),
      ),
    );
  }
}
