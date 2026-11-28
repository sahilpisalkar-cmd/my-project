import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/profile.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'Sahil Pisalkar');
  final _mobileController = TextEditingController(text: '9876543210');
  final _upiController = TextEditingController(text: 'sahil@okhdfcbank');
  final _openingBalController = TextEditingController(text: '15000');

  String _selectedBank = 'HDFC Bank';

  final List<String> _indianBanks = [
    'HDFC Bank',
    'State Bank of India (SBI)',
    'ICICI Bank',
    'Axis Bank',
    'Kotak Mahindra Bank',
    'Punjab National Bank (PNB)',
    'Bank of Baroda',
    'Canara Bank',
    'IndusInd Bank',
    'Union Bank of India',
    'Federal Bank',
    'IDFC FIRST Bank',
  ];

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Setup FastPay Profile'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueLight.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.shield_outlined, color: AppColors.primaryBlue),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'All data is stored securely on your device only. No custom server or cloud upload.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF0D47A1)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Full Name
                const Text('Full Name', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    hintText: 'Enter your name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your name' : null,
                ),
                const SizedBox(height: 16),

                // Mobile Number
                const Text('Mobile Number', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    prefixText: '+91 ',
                    hintText: '10-digit mobile number',
                    prefixIcon: Icon(Icons.phone_outlined),
                    counterText: '',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length != 10) {
                      return 'Enter a valid 10-digit number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Primary Bank
                const Text('Select Your Primary Bank', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: _selectedBank,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.account_balance_outlined),
                  ),
                  items: _indianBanks.map((bank) {
                    return DropdownMenuItem(value: bank, child: Text(bank));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedBank = val);
                  },
                ),
                const SizedBox(height: 16),

                // UPI ID
                const Text('Your UPI ID (VPA)', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _upiController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. yourname@okhdfcbank',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: (v) {
                    if (v == null || !v.contains('@')) {
                      return 'Enter a valid UPI ID (e.g. mobile@upi)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Initial Tracked Balance
                const Text('Initial Tracked Balance (₹)', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _openingBalController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Enter approximate current bank balance',
                    prefixIcon: Icon(Icons.currency_rupee),
                    helperText: 'FastPay tracks this balance locally as you transact.',
                  ),
                  validator: (v) {
                    if (v == null || double.tryParse(v) == null) {
                      return 'Please enter a valid balance';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // Submit Button
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final profile = UserProfile(
                        id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
                        name: _nameController.text.trim(),
                        mobile: _mobileController.text.trim(),
                        upiId: _upiController.text.trim(),
                        bankName: _selectedBank,
                        createdAt: DateTime.now(),
                      );

                      final openingBal = double.parse(_openingBalController.text.trim());

                      await storage.saveProfile(profile);
                      await storage.updateSettings(openingBalance: openingBal);

                      if (mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                        );
                      }
                    }
                  },
                  child: const Text('Get Started with FastPay'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
