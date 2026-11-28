import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/profile.dart';
import '../models/transaction.dart';
import '../models/ledger_entry.dart';
import '../models/biller.dart';
import '../models/app_notification.dart';

/// Database and Storage Service for FastPay.
/// Provides atomic operations for transactions & ledger, expense tracking,
/// and audit trail tracking as required by PRD Section 7, 8 & 10.
class StorageService extends ChangeNotifier {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  UserProfile? _profile;
  double _openingBalance = 15000.0;
  double _monthlySalary = 65000.0; // User monthly income for expense tracking
  bool _appLockEnabled = false;
  String _appPin = '1234';
  bool _hideBalance = false;
  
  final List<FastPayTransaction> _transactions = [];
  final List<LedgerEntry> _ledgerEntries = [];
  final List<Biller> _billers = [];
  final List<AppNotification> _notifications = [];

  bool _initialized = false;
  bool get isInitialized => _initialized;

  UserProfile? get profile => _profile;
  double get openingBalance => _openingBalance;
  double get monthlySalary => _monthlySalary;
  bool get appLockEnabled => _appLockEnabled;
  String get appPin => _appPin;
  bool get hideBalance => _hideBalance;

  List<FastPayTransaction> get transactions => List.unmodifiable(_transactions);
  List<LedgerEntry> get ledgerEntries => List.unmodifiable(_ledgerEntries);
  List<Biller> get billers => List.unmodifiable(_billers);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  Future<void> init() async {
    if (_initialized) return;

    // Seed default sample data if completely first time
    _loadSampleData();
    _initialized = true;
    notifyListeners();
  }

  void _loadSampleData() {
    // Default Profile
    _profile = UserProfile(
      id: 'usr_001',
      name: 'Sahil Pisalkar',
      mobile: '9876543210',
      upiId: 'sahil@okhdfcbank',
      bankName: 'HDFC Bank',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    );

    // Initial Ledger Entry: Opening balance
    _ledgerEntries.add(
      LedgerEntry(
        id: 'ledg_001',
        entryType: LedgerEntryType.credit,
        amount: _openingBalance,
        runningBalance: _openingBalance,
        timestamp: DateTime.now().subtract(const Duration(days: 30)),
        description: 'Opening balance setup',
      ),
    );

    // Seed realistic billers / contacts
    _billers.addAll([
      Biller(
        id: 'b_01',
        category: 'recharge',
        name: 'Dad Mobile (Jio)',
        upiId: 'jiorecharge@upi',
        accountNumber: '9820011223',
        savedAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      Biller(
        id: 'b_02',
        category: 'electricity',
        name: 'Home Power (MSEDCL)',
        upiId: 'msedcl@sbi',
        accountNumber: '028650019234',
        dueDay: 15,
        savedAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
      Biller(
        id: 'b_03',
        category: 'loan',
        name: 'HDFC Personal Loan EMI',
        upiId: 'hdfcloan@hdfcbank',
        accountNumber: 'HL-99281-2024',
        dueDay: 5,
        savedAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
      Biller(
        id: 'b_04',
        category: 'contact',
        name: 'Amit Sharma (Apartment Rent)',
        upiId: 'amitsharma@paytm',
        accountNumber: '9819000001',
        savedAt: DateTime.now().subtract(const Duration(days: 8)),
      ),
    ]);

    // Seed realistic past transactions with expense categories (EMI, Rent, Food, Recharge, etc.)
    final now = DateTime.now();

    // 1. Rent Payment (Debited)
    final tRent = FastPayTransaction(
      id: 'fp_txn_100',
      type: TransactionType.directUpi,
      expenseCategory: ExpenseCategory.rent,
      payeeName: 'Amit Sharma (House Rent)',
      payeeUpiId: 'amitsharma@paytm',
      amount: 18000.0,
      note: 'October House Rent',
      status: TransactionStatus.success,
      upiTxnId: 'TXN4910294101',
      approvalRefNo: 'APP391021',
      balanceBefore: 33000.0,
      balanceAfter: 15000.0,
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now.subtract(const Duration(days: 5)),
    );
    _transactions.add(tRent);

    // 2. Loan EMI (Debited)
    final tLoan = FastPayTransaction(
      id: 'fp_txn_104',
      type: TransactionType.loan,
      expenseCategory: ExpenseCategory.emi,
      payeeName: 'HDFC Bank Loan EMI',
      payeeUpiId: 'hdfcloan@hdfcbank',
      amount: 8500.0,
      note: 'Car Loan EMI - Oct',
      status: TransactionStatus.success,
      upiTxnId: 'TXN4910294105',
      approvalRefNo: 'APP391025',
      balanceBefore: 41500.0,
      balanceAfter: 33000.0,
      createdAt: now.subtract(const Duration(days: 10)),
      updatedAt: now.subtract(const Duration(days: 10)),
    );
    _transactions.add(tLoan);

    // 3. Coffee / Food (Debited)
    final t1 = FastPayTransaction(
      id: 'fp_txn_101',
      type: TransactionType.qr,
      expenseCategory: ExpenseCategory.food,
      payeeName: 'Blue Tokai Coffee',
      payeeUpiId: 'bluetokai@icici',
      amount: 240.0,
      note: 'Morning cappuccino',
      status: TransactionStatus.success,
      upiTxnId: 'TXN4910294102',
      approvalRefNo: 'APP391024',
      balanceBefore: 15000.0,
      balanceAfter: 14760.0,
      createdAt: now.subtract(const Duration(hours: 3)),
      updatedAt: now.subtract(const Duration(hours: 3)),
    );
    _transactions.add(t1);

    // 4. Failed recharge txn (money safe)
    final t2 = FastPayTransaction(
      id: 'fp_txn_102',
      type: TransactionType.recharge,
      expenseCategory: ExpenseCategory.recharge,
      payeeName: 'Airtel Prepaid',
      payeeUpiId: 'airtelpayments@airtel',
      amount: 499.0,
      note: 'Monthly recharge',
      status: TransactionStatus.failed,
      failureReason: 'Bank server timeout. The bank declined the request before funds moved. No money was deducted.',
      upiTxnId: 'TXN4910294103',
      balanceBefore: 14760.0,
      balanceAfter: 14760.0,
      createdAt: now.subtract(const Duration(days: 1, hours: 2)),
      updatedAt: now.subtract(const Duration(days: 1, hours: 2)),
    );
    _transactions.add(t2);

    // 5. Pending grocery txn (holds money)
    final t3 = FastPayTransaction(
      id: 'fp_txn_103',
      type: TransactionType.qr,
      expenseCategory: ExpenseCategory.food,
      payeeName: 'Nature\'s Basket Supermarket',
      payeeUpiId: 'naturesbasket@hdfcbank',
      amount: 850.0,
      note: 'Weekly groceries',
      status: TransactionStatus.pending,
      upiTxnId: 'TXN4910294104',
      balanceBefore: 14760.0,
      balanceAfter: 13910.0, // On hold
      createdAt: now.subtract(const Duration(minutes: 45)),
      updatedAt: now.subtract(const Duration(minutes: 45)),
    );
    _transactions.add(t3);

    // Notifications
    _notifications.addAll([
      AppNotification(
        id: 'n_1',
        title: 'Payment Processing (₹850.00)',
        body: 'Nature\'s Basket payment is processing. ₹850 is placed on hold.',
        transactionId: t3.id,
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 45)),
        type: 'pending_reminder',
      ),
      AppNotification(
        id: 'n_2',
        title: 'Payment Successful (₹240.00)',
        body: '₹240 paid to Blue Tokai Coffee. Updated balance: ₹14,760.00.',
        transactionId: t1.id,
        isRead: true,
        createdAt: now.subtract(const Duration(hours: 3)),
        type: 'payment',
      ),
      AppNotification(
        id: 'n_3',
        title: 'Payment Failed - Money Safe',
        body: 'Recharge of ₹499 failed due to bank timeout. Your money was not deducted.',
        transactionId: t2.id,
        isRead: true,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        type: 'payment',
      ),
    ]);
  }

  // --- Profile Operations ---
  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
    notifyListeners();
  }

  Future<void> updateMonthlySalary(double salary) async {
    _monthlySalary = salary;
    notifyListeners();
  }

  Future<void> updateSettings({
    double? openingBalance,
    double? monthlySalary,
    bool? appLockEnabled,
    String? appPin,
    bool? hideBalance,
  }) async {
    if (monthlySalary != null) _monthlySalary = monthlySalary;
    if (openingBalance != null) {
      final diff = openingBalance - _openingBalance;
      _openingBalance = openingBalance;
      _ledgerEntries.add(
        LedgerEntry(
          id: 'adj_${DateTime.now().millisecondsSinceEpoch}',
          entryType: LedgerEntryType.manualAdjust,
          amount: diff.abs(),
          runningBalance: openingBalance,
          timestamp: DateTime.now(),
          description: diff >= 0
              ? 'Manual balance adjustment (Bank Sync +₹${diff.toStringAsFixed(2)})'
              : 'Manual balance adjustment (Bank Sync -₹${diff.abs().toStringAsFixed(2)})',
        ),
      );
    }
    if (appLockEnabled != null) _appLockEnabled = appLockEnabled;
    if (appPin != null) _appPin = appPin;
    if (hideBalance != null) _hideBalance = hideBalance;
    notifyListeners();
  }

  // --- Atomic Payment Transactions & Ledger (PRD Section 7.2) ---
  Future<void> recordTransactionWithLedger(FastPayTransaction transaction) async {
    final index = _transactions.indexWhere((t) => t.id == transaction.id);
    if (index >= 0) {
      _transactions[index] = transaction;
    } else {
      _transactions.insert(0, transaction);
    }

    final currentAvail = calculateAvailableBalance();

    if (transaction.status == TransactionStatus.success) {
      _ledgerEntries.insert(
        0,
        LedgerEntry(
          id: 'ledg_${DateTime.now().millisecondsSinceEpoch}',
          transactionId: transaction.id,
          entryType: LedgerEntryType.debit,
          amount: transaction.amount,
          runningBalance: currentAvail,
          timestamp: DateTime.now(),
          description: 'Payment to ${transaction.payeeName}',
        ),
      );
    } else if (transaction.status == TransactionStatus.pending) {
      _ledgerEntries.insert(
        0,
        LedgerEntry(
          id: 'ledg_${DateTime.now().millisecondsSinceEpoch}',
          transactionId: transaction.id,
          entryType: LedgerEntryType.hold,
          amount: transaction.amount,
          runningBalance: currentAvail,
          timestamp: DateTime.now(),
          description: 'Amount placed on hold for ${transaction.payeeName}',
        ),
      );
    }

    notifyListeners();
  }

  /// Resolution for Pending transactions (PRD Section 7.3)
  Future<void> resolvePendingTransaction({
    required String transactionId,
    required TransactionStatus resolvedStatus,
    String? note,
  }) async {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index < 0) return;

    final oldTxn = _transactions[index];
    if (oldTxn.status != TransactionStatus.pending &&
        oldTxn.status != TransactionStatus.initiated) {
      return;
    }

    final updatedTxn = oldTxn.copyWith(
      status: resolvedStatus,
      updatedAt: DateTime.now(),
      resolvedBy: 'manual',
      failureReason: resolvedStatus == TransactionStatus.failed
          ? 'Manually confirmed failed by user.'
          : null,
    );

    _transactions[index] = updatedTxn;

    if (resolvedStatus == TransactionStatus.failed ||
        resolvedStatus == TransactionStatus.cancelled) {
      _ledgerEntries.insert(
        0,
        LedgerEntry(
          id: 'rel_${DateTime.now().millisecondsSinceEpoch}',
          transactionId: oldTxn.id,
          entryType: LedgerEntryType.release,
          amount: oldTxn.amount,
          runningBalance: calculateAvailableBalance(),
          timestamp: DateTime.now(),
          description: 'Hold released for ${oldTxn.payeeName} (Marked as Failed)',
        ),
      );
    } else if (resolvedStatus == TransactionStatus.success) {
      _ledgerEntries.insert(
        0,
        LedgerEntry(
          id: 'cnf_${DateTime.now().millisecondsSinceEpoch}',
          transactionId: oldTxn.id,
          entryType: LedgerEntryType.debit,
          amount: oldTxn.amount,
          runningBalance: calculateAvailableBalance(),
          timestamp: DateTime.now(),
          description: 'Hold finalized to confirmed debit for ${oldTxn.payeeName}',
        ),
      );
    }

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        title: resolvedStatus == TransactionStatus.success
            ? 'Pending Payment Resolved: Success'
            : 'Pending Payment Resolved: Failed',
        body: resolvedStatus == TransactionStatus.success
            ? '₹${oldTxn.amount.toStringAsFixed(2)} to ${oldTxn.payeeName} confirmed.'
            : 'Hold of ₹${oldTxn.amount.toStringAsFixed(2)} released back to balance.',
        transactionId: oldTxn.id,
        createdAt: DateTime.now(),
        type: 'pending_reminder',
      ),
    );

    notifyListeners();
  }

  // --- Balance Formula (PRD Section 7.2) ---
  double calculateAvailableBalance() {
    double debits = 0.0;
    double holds = 0.0;
    double credits = 0.0;

    for (var txn in _transactions) {
      if (txn.status == TransactionStatus.success) {
        debits += txn.amount;
      } else if (txn.status == TransactionStatus.pending) {
        holds += txn.amount;
      }
    }

    return _openingBalance + credits - debits - holds;
  }

  double calculateOnHoldAmount() {
    double holds = 0.0;
    for (var txn in _transactions) {
      if (txn.status == TransactionStatus.pending) {
        holds += txn.amount;
      }
    }
    return holds;
  }

  // --- Monthly Expense Tracking Engine ---
  Map<ExpenseCategory, double> calculateMonthlyExpensesByCategory() {
    final Map<ExpenseCategory, double> breakdown = {
      ExpenseCategory.emi: 0.0,
      ExpenseCategory.rent: 0.0,
      ExpenseCategory.food: 0.0,
      ExpenseCategory.recharge: 0.0,
      ExpenseCategory.shopping: 0.0,
      ExpenseCategory.other: 0.0,
    };

    for (var txn in _transactions) {
      if (txn.status == TransactionStatus.success) {
        breakdown[txn.expenseCategory] = (breakdown[txn.expenseCategory] ?? 0.0) + txn.amount;
      }
    }

    return breakdown;
  }

  double calculateTotalMonthlyExpenses() {
    double total = 0.0;
    for (var txn in _transactions) {
      if (txn.status == TransactionStatus.success) {
        total += txn.amount;
      }
    }
    return total;
  }

  // --- Billers ---
  Future<void> saveBiller(Biller biller) async {
    final idx = _billers.indexWhere((b) => b.accountNumber == biller.accountNumber);
    if (idx >= 0) {
      _billers[idx] = biller;
    } else {
      _billers.insert(0, biller);
    }
    notifyListeners();
  }

  // --- Notifications ---
  Future<void> markNotificationAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  Future<void> markAllNotificationsAsRead() async {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  Future<void> clearAllNotifications() async {
    _notifications.clear();
    notifyListeners();
  }

  // --- Reset All App Data ---
  Future<void> resetAllData() async {
    _profile = null;
    _transactions.clear();
    _ledgerEntries.clear();
    _billers.clear();
    _notifications.clear();
    _openingBalance = 10000.0;
    _monthlySalary = 65000.0;
    _appLockEnabled = false;
    _hideBalance = false;
    _initialized = false;
    notifyListeners();
  }
}
