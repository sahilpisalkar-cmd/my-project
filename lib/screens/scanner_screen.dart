import 'package:flutter/material.dart';
import '../services/upi_service.dart';
import '../theme/app_theme.dart';
import 'confirm_payment_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({Key? key}) : super(key: key);

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _isFlashOn = false;
  final TextEditingController _manualInputController = TextEditingController();

  // Preset sample QR codes for convenient instant testing & demonstration
  final List<Map<String, String>> _sampleQrs = [
    {
      'title': 'Blue Tokai Cafe',
      'qr': 'upi://pay?pa=bluetokai@icici&pn=Blue%20Tokai%20Coffee&am=280.00&cu=INR&tn=Coffee%20and%20croissant',
    },
    {
      'title': 'Nature\'s Basket Grocery',
      'qr': 'upi://pay?pa=naturesbasket@hdfcbank&pn=Nature\'s%20Basket&am=1250.00&cu=INR&tn=Groceries',
    },
    {
      'title': 'Apollo Pharmacy',
      'qr': 'upi://pay?pa=apollopharmacy@axisbank&pn=Apollo%20Pharmacy&am=420.00&cu=INR&tn=Medicines',
    },
    {
      'title': 'Sharma Kirana Store',
      'qr': 'upi://pay?pa=sharmakirana@paytm&pn=Sharma%20Kirana&cu=INR',
    },
  ];

  void _handleQrCode(String code) {
    final details = UpiService.parseUpiUri(code);
    if (details == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("This isn't a valid UPI QR code."),
          backgroundColor: AppColors.failed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (ctx) => ConfirmPaymentScreen(
          payeeName: details.payeeName,
          payeeUpiId: details.payeeUpiId,
          defaultAmount: details.amount,
          defaultNote: details.note,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan UPI QR', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: Icon(_isFlashOn ? Icons.flash_on : Icons.flash_off, color: Colors.white),
            onPressed: () {
              setState(() {
                _isFlashOn = !_isFlashOn;
              });
            },
            tooltip: 'Flash Toggle',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Viewfinder simulation
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // QR Viewfinder Box
                Container(
                  width: 270,
                  height: 270,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.primaryBlue, width: 3),
                  ),
                  child: Stack(
                    children: [
                      // Scanner crosshairs
                      Align(
                        alignment: Alignment.center,
                        child: Container(
                          width: double.infinity,
                          height: 2,
                          color: AppColors.accentGreen.withOpacity(0.8),
                        ),
                      ),
                      Center(
                        child: Icon(
                          Icons.qr_code_scanner,
                          size: 110,
                          color: Colors.white.withOpacity(0.15),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Align QR code within the frame to pay',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 20),

                // Fast testing sample QR buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.touch_app, size: 16, color: Colors.white54),
                          SizedBox(width: 6),
                          Text(
                            'Or pick a demo merchant QR:',
                            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: _sampleQrs.map((item) {
                          return ActionChip(
                            backgroundColor: const Color(0xFF263238),
                            labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
                            avatar: const Icon(Icons.storefront, size: 16, color: Color(0xFF81D4FA)),
                            label: Text(item['title']!),
                            onPressed: () => _handleQrCode(item['qr']!),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom Bar: Paste QR or Manual UPI
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryBlue,
                elevation: 4,
              ),
              icon: const Icon(Icons.link_rounded),
              label: const Text('Enter or Paste UPI Code / Link'),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  builder: (ctx) => Padding(
                    padding: EdgeInsets.only(
                      left: 20,
                      right: 20,
                      top: 20,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Paste UPI Link or QR Text',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _manualInputController,
                          decoration: const InputDecoration(
                            hintText: 'upi://pay?pa=example@bank&pn=Example',
                            prefixIcon: Icon(Icons.qr_code_rounded),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            final code = _manualInputController.text.trim();
                            Navigator.pop(ctx);
                            _handleQrCode(code);
                          },
                          child: const Text('Proceed to Pay'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
