import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'onboarding_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _customAmountController = TextEditingController();
  double? _customReceiveAmount;

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final profile = storage.profile;

    if (profile == null) {
      return const Scaffold(
        body: Center(child: Text('No profile found')),
      );
    }

    // Build UPI Receive URI
    final receiveUri = _customReceiveAmount != null && _customReceiveAmount! > 0
        ? 'upi://pay?pa=${profile.upiId}&pn=${Uri.encodeComponent(profile.name)}&am=${_customReceiveAmount!.toStringAsFixed(2)}&cu=INR'
        : 'upi://pay?pa=${profile.upiId}&pn=${Uri.encodeComponent(profile.name)}&cu=INR';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('My Profile & QR'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // User Avatar & Name
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primaryBlueLight,
              child: Text(
                profile.name.isNotEmpty ? profile.name[0].toUpperCase() : 'U',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              profile.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '+91 ${profile.mobile}',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${profile.bankName} • ${profile.upiId}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Receive QR Code Card (FR-PR-3)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.qr_code_2_rounded, color: AppColors.primaryBlue),
                      SizedBox(width: 8),
                      Text(
                        'Scan to Pay Me via UPI',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: QrImageView(
                      data: receiveUri,
                      version: QrVersions.auto,
                      size: 200.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.upiId,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  if (_customReceiveAmount != null && _customReceiveAmount! > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Requesting ₹${_customReceiveAmount!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Actions: Add Amount / Share / Save
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(120, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: Text(_customReceiveAmount == null ? 'Set Amount' : 'Edit Amount'),
                        onPressed: () {
                          _showSetAmountModal(context);
                        },
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(120, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text('Share QR'),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('UPI QR shared to clipboard')),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Settings & Security Options (FR-PR-5)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('App Lock (PIN Protection)'),
                    subtitle: const Text('Prompt for 4-digit PIN on app launch'),
                    secondary: const Icon(Icons.lock_outline_rounded, color: AppColors.primaryBlue),
                    value: storage.appLockEnabled,
                    onChanged: (val) {
                      storage.updateSettings(appLockEnabled: val);
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Hide Balance by Default'),
                    subtitle: const Text('Obscure balance on Home screen for privacy'),
                    secondary: const Icon(Icons.visibility_off_outlined, color: AppColors.primaryBlue),
                    value: storage.hideBalance,
                    onChanged: (val) {
                      storage.updateSettings(hideBalance: val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // About & Reset (FR-PR-4 & FR-PR-6)
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: Colors.grey),
              title: const Text('About FastPay'),
              subtitle: const Text('v1.0 (Draft) • Offline-First UPI Client'),
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'FastPay',
                  applicationVersion: '1.0.0',
                  applicationLegalese: 'FastPay operates as an intent-based client. All data stored on-device.',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: Colors.grey),
              title: const Text('Privacy Policy'),
              subtitle: const Text('Zero server tracking • Your data stays on phone'),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('FastPay stores 100% of data locally on your device.')),
                );
              },
            ),
            const SizedBox(height: 12),

            // Reset App Data Button
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.failed),
              icon: const Icon(Icons.delete_forever_rounded),
              label: const Text('Reset All Local Data', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () {
                _showResetConfirmDialog(context, storage);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showSetAmountModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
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
            const Text('Set Request Amount', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _customAmountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                prefixText: '₹ ',
                hintText: 'Enter amount to receive',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final amt = double.tryParse(_customAmountController.text.trim());
                setState(() {
                  _customReceiveAmount = amt;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Apply to QR Code'),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetConfirmDialog(BuildContext context, StorageService storage) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reset All App Data?'),
        content: const Text(
          'This will permanently erase all local profiles, transaction records, and ledger balances. This action cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.failed),
            onPressed: () async {
              Navigator.pop(ctx);
              await storage.resetAllData();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (c) => const OnboardingScreen()),
                  (r) => false,
                );
              }
            },
            child: const Text('Reset Everything'),
          ),
        ],
      ),
    );
  }
}
