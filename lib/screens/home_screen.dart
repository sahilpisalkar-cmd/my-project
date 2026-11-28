import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';
import '../services/recovery_service.dart';
import '../theme/app_theme.dart';
import '../models/transaction.dart';
import '../widgets/balance_card.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/custom_bottom_nav.dart';
import 'scanner_screen.dart';
import 'history_screen.dart';
import 'search_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'recharge_screen.dart';
import 'electricity_screen.dart';
import 'loan_screen.dart';
import 'confirm_payment_screen.dart';
import 'payment_result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Index 0: Search (left of Home), Index 1: Home (default active), Index 2: History, Index 3: Alerts
  int _currentTabIndex = 1;
  bool _recoveryChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_recoveryChecked) {
      _recoveryChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkStartupRecovery();
      });
    }
  }

  void _checkStartupRecovery() {
    final storage = Provider.of<StorageService>(context, listen: false);
    final unresolved = RecoveryService.checkUnresolvedPayments(storage);
    if (unresolved != null) {
      RecoveryService.showRecoveryDialog(
        context: context,
        transaction: unresolved,
        storage: storage,
        onResolved: () => setState(() {}),
      );
    }
  }

  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (ctx) => const ScannerScreen()),
    );
  }

  void _openDemoFailedScreen() {
    final storage = Provider.of<StorageService>(context, listen: false);
    final balance = storage.calculateAvailableBalance();
    
    // Create or show the sample failed transaction
    final failedTxn = FastPayTransaction(
      id: 'FP-FAIL-DEMO',
      type: TransactionType.recharge,
      payeeName: 'Airtel Prepaid',
      payeeUpiId: 'airtelpayments@airtel',
      amount: 499.0,
      note: 'Monthly 5G Data Pack',
      status: TransactionStatus.failed,
      failureReason: 'Bank server timeout. The bank declined the request before any funds moved.',
      approvalRefNo: 'FAIL-994102',
      balanceBefore: balance,
      balanceAfter: balance, // No deduction
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => PaymentResultScreen(transaction: failedTxn),
      ),
    );
  }

  void _promptDirectUpi() {
    final upiController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Send to UPI ID', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter recipient\'s UPI ID / Virtual Payment Address'),
            const SizedBox(height: 12),
            TextField(
              controller: upiController,
              decoration: const InputDecoration(
                hintText: 'e.g. merchant@icici or 9876543210@upi',
                prefixIcon: Icon(Icons.alternate_email),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final upi = upiController.text.trim();
              if (upi.isNotEmpty && upi.contains('@')) {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ConfirmPaymentScreen(
                      payeeName: upi.split('@').first.toUpperCase(),
                      payeeUpiId: upi,
                      defaultAmount: null,
                    ),
                  ),
                );
              }
            },
            child: const Text('Proceed'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);

    // Navigation: 0 = Search (left of Home), 1 = Home, 2 = History, 3 = Notifications
    Widget bodyContent;
    switch (_currentTabIndex) {
      case 0:
        bodyContent = const SearchScreen();
        break;
      case 2:
        bodyContent = const HistoryScreen();
        break;
      case 3:
        bodyContent = const NotificationsScreen();
        break;
      case 1:
      default:
        bodyContent = _buildHomeDashboard(storage);
        break;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: bodyContent,
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _currentTabIndex,
        unreadCount: storage.unreadNotificationCount,
        onTabSelected: (index) {
          setState(() {
            _currentTabIndex = index;
          });
        },
        onScanPressed: _openScanner,
      ),
    );
  }

  Widget _buildHomeDashboard(StorageService storage) {
    final profile = storage.profile;
    final recentTxns = storage.transactions.take(4).toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar: Logo & Profile
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1565C0), Color(0xFF2E7D32)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 10),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                          children: [
                            TextSpan(text: 'Fast', style: TextStyle(color: Color(0xFF1565C0))),
                            TextSpan(text: 'Pay', style: TextStyle(color: Color(0xFF2E7D32))),
                          ],
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (ctx) => const ProfileScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primaryBlue.withOpacity(0.3), width: 1.5),
                      ),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primaryBlueLight,
                        child: Text(
                          profile != null && profile.name.isNotEmpty
                              ? profile.name[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Balance Card (PRD Section 8.2 & 8.2.3)
              BalanceCard(storage: storage),
              const SizedBox(height: 20),

              // Prominent Failed Payment Demonstration Banner (Addresses User's Core Need)
              InkWell(
                onTap: _openDemoFailedScreen,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFFCDD2), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFCDD2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.cancel_rounded, color: Color(0xFFD32F2F), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Tap to See: Failed Payment Screen',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB71C1C),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Instant answer to "Did my money get deducted?" (Money Safe + Retry)',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF5D4037),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFFD32F2F)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Quick Action Grid (Scan QR removed per user instruction; 4 clean actions)
              const Text(
                'Quick Payments',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildQuickAction(
                    icon: Icons.phone_android_rounded,
                    label: 'Recharge',
                    color: const Color(0xFF00897B),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (ctx) => const RechargeScreen()),
                      );
                    },
                  ),
                  _buildQuickAction(
                    icon: Icons.electric_bolt_rounded,
                    label: 'Electricity',
                    color: const Color(0xFFE65100),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (ctx) => const ElectricityScreen()),
                      );
                    },
                  ),
                  _buildQuickAction(
                    icon: Icons.account_balance_rounded,
                    label: 'Loan EMI',
                    color: const Color(0xFF6A1B9A),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (ctx) => const LoanScreen()),
                      );
                    },
                  ),
                  _buildQuickAction(
                    icon: Icons.send_rounded,
                    label: 'To UPI ID',
                    color: const Color(0xFF2E7D32),
                    onTap: _promptDirectUpi,
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Recent Transactions Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212121),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _currentTabIndex = 2; // switch to History tab
                      });
                    },
                    child: const Text('See All'),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              if (recentTxns.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      Text(
                        'No transactions yet',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                      ),
                    ],
                  ),
                )
              else
                ...recentTxns.map((txn) {
                  return InkWell(
                    onTap: () {
                      // If transaction is failed or pending, directly show full Result Screen with "Where is my money?"
                      if (txn.status == TransactionStatus.failed ||
                          txn.status == TransactionStatus.failedAmountDeducted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (ctx) => PaymentResultScreen(transaction: txn)),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => PaymentResultScreen(transaction: txn),
                          ),
                        );
                      }
                    },
                    child: TransactionTile(transaction: txn),
                  );
                }).toList(),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 76,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF37474F),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
