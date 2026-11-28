import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum TransactionStatus {
  initiated,
  success,
  failed,
  pending,
  failedAmountDeducted,
  cancelled,
}

enum TransactionType {
  qr,
  recharge,
  electricity,
  loan,
  directUpi,
}

enum ExpenseCategory {
  emi,
  rent,
  food,
  recharge,
  shopping,
  other,
}

class FastPayTransaction {
  final String id;
  final TransactionType type;
  final ExpenseCategory expenseCategory;
  final String payeeName;
  final String payeeUpiId;
  final double amount;
  final String note;
  final TransactionStatus status;
  final String? failureReason;
  final String? upiTxnId;
  final String? approvalRefNo;
  final double balanceBefore;
  final double balanceAfter;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String resolvedBy; // 'auto' | 'manual'

  FastPayTransaction({
    required this.id,
    required this.type,
    this.expenseCategory = ExpenseCategory.other,
    required this.payeeName,
    required this.payeeUpiId,
    required this.amount,
    this.note = '',
    required this.status,
    this.failureReason,
    this.upiTxnId,
    this.approvalRefNo,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedBy = 'auto',
  });

  // PRD Section 7.1 "Where is my money?" plain language explanation
  String get whereIsMyMoneyMessage {
    switch (status) {
      case TransactionStatus.success:
        return '₹${amount.toStringAsFixed(2)} was safely debited from your bank account and credited to $payeeName.';
      case TransactionStatus.failed:
        return 'Your money was NOT deducted. It remains completely safe in your bank account.';
      case TransactionStatus.pending:
        return '₹${amount.toStringAsFixed(2)} is currently placed ON HOLD. We are waiting for bank confirmation. Please do not retry the payment yet.';
      case TransactionStatus.failedAmountDeducted:
        return 'Money was debited from your bank account, but payment failed at the receiver\'s bank. NPCI & bank rules state it will be automatically refunded within 3–5 working days.';
      case TransactionStatus.cancelled:
        return 'You cancelled the payment before approval. No money was deducted from your account.';
      case TransactionStatus.initiated:
        return 'Transaction has been initiated with your UPI app.';
    }
  }

  String get statusDisplayTitle {
    switch (status) {
      case TransactionStatus.success:
        return 'Payment Successful';
      case TransactionStatus.failed:
        return 'Payment Failed';
      case TransactionStatus.pending:
        return 'Payment Processing';
      case TransactionStatus.failedAmountDeducted:
        return 'Refund in Progress';
      case TransactionStatus.cancelled:
        return 'Payment Cancelled';
      case TransactionStatus.initiated:
        return 'Payment Initiated';
    }
  }

  Color get statusColor {
    switch (status) {
      case TransactionStatus.success:
        return AppColors.success;
      case TransactionStatus.failed:
      case TransactionStatus.failedAmountDeducted:
        return AppColors.failed;
      case TransactionStatus.pending:
      case TransactionStatus.initiated:
        return AppColors.pending;
      case TransactionStatus.cancelled:
        return AppColors.cancelled;
    }
  }

  Color get statusBgColor {
    switch (status) {
      case TransactionStatus.success:
        return AppColors.successBg;
      case TransactionStatus.failed:
      case TransactionStatus.failedAmountDeducted:
        return AppColors.failedBg;
      case TransactionStatus.pending:
      case TransactionStatus.initiated:
        return AppColors.pendingBg;
      case TransactionStatus.cancelled:
        return AppColors.cancelledBg;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case TransactionStatus.success:
        return Icons.check_circle_rounded;
      case TransactionStatus.failed:
      case TransactionStatus.failedAmountDeducted:
        return Icons.cancel_rounded;
      case TransactionStatus.pending:
      case TransactionStatus.initiated:
        return Icons.access_time_filled_rounded;
      case TransactionStatus.cancelled:
        return Icons.do_not_disturb_on_rounded;
    }
  }

  String get expenseCategoryLabel {
    switch (expenseCategory) {
      case ExpenseCategory.emi:
        return 'EMI & Loans';
      case ExpenseCategory.rent:
        return 'Rent & Bills';
      case ExpenseCategory.food:
        return 'Food & Dining';
      case ExpenseCategory.recharge:
        return 'Recharge & Tech';
      case ExpenseCategory.shopping:
        return 'Shopping';
      case ExpenseCategory.other:
        return 'Others';
    }
  }

  IconData get expenseCategoryIcon {
    switch (expenseCategory) {
      case ExpenseCategory.emi:
        return Icons.account_balance_rounded;
      case ExpenseCategory.rent:
        return Icons.home_rounded;
      case ExpenseCategory.food:
        return Icons.restaurant_rounded;
      case ExpenseCategory.recharge:
        return Icons.phone_android_rounded;
      case ExpenseCategory.shopping:
        return Icons.shopping_bag_rounded;
      case ExpenseCategory.other:
        return Icons.category_rounded;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'expenseCategory': expenseCategory.name,
      'payeeName': payeeName,
      'payeeUpiId': payeeUpiId,
      'amount': amount,
      'note': note,
      'status': status.name,
      'failureReason': failureReason,
      'upiTxnId': upiTxnId,
      'approvalRefNo': approvalRefNo,
      'balanceBefore': balanceBefore,
      'balanceAfter': balanceAfter,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'resolvedBy': resolvedBy,
    };
  }

  factory FastPayTransaction.fromMap(Map<String, dynamic> map) {
    return FastPayTransaction(
      id: map['id'] ?? '',
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TransactionType.qr,
      ),
      expenseCategory: ExpenseCategory.values.firstWhere(
        (e) => e.name == map['expenseCategory'],
        orElse: () => ExpenseCategory.other,
      ),
      payeeName: map['payeeName'] ?? '',
      payeeUpiId: map['payeeUpiId'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      note: map['note'] ?? '',
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TransactionStatus.initiated,
      ),
      failureReason: map['failureReason'],
      upiTxnId: map['upiTxnId'],
      approvalRefNo: map['approvalRefNo'],
      balanceBefore: (map['balanceBefore'] as num?)?.toDouble() ?? 0.0,
      balanceAfter: (map['balanceAfter'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] ?? '') ?? DateTime.now(),
      resolvedBy: map['resolvedBy'] ?? 'auto',
    );
  }

  FastPayTransaction copyWith({
    TransactionStatus? status,
    ExpenseCategory? expenseCategory,
    String? failureReason,
    String? upiTxnId,
    String? approvalRefNo,
    double? balanceAfter,
    DateTime? updatedAt,
    String? resolvedBy,
  }) {
    return FastPayTransaction(
      id: id,
      type: type,
      expenseCategory: expenseCategory ?? this.expenseCategory,
      payeeName: payeeName,
      payeeUpiId: payeeUpiId,
      amount: amount,
      note: note,
      status: status ?? this.status,
      failureReason: failureReason ?? this.failureReason,
      upiTxnId: upiTxnId ?? this.upiTxnId,
      approvalRefNo: approvalRefNo ?? this.approvalRefNo,
      balanceBefore: balanceBefore,
      balanceAfter: balanceAfter ?? this.balanceAfter,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }
}
