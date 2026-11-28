import 'dart:math';
import 'package:url_launcher/url_launcher.dart';
import '../models/transaction.dart';

class UpiPaymentDetails {
  final String payeeUpiId;
  final String payeeName;
  final double? amount;
  final String? note;
  final String? transactionRef;
  final String? merchantCode;

  UpiPaymentDetails({
    required this.payeeUpiId,
    required this.payeeName,
    this.amount,
    this.note,
    this.transactionRef,
    this.merchantCode,
  });
}

class UpiService {
  /// Validates standard UPI ID format (e.g., user@okhdfcbank, name@upi)
  static bool isValidUpiId(String upiId) {
    if (upiId.trim().isEmpty) return false;
    final regex = RegExp(r'^[\w.\-]{2,256}@[a-zA-Z0-9]{2,64}$');
    return regex.hasMatch(upiId.trim());
  }

  /// Parses an Indian UPI QR code or link (upi://pay?...)
  static UpiPaymentDetails? parseUpiUri(String uriString) {
    try {
      final uri = Uri.parse(uriString.trim());
      if (uri.scheme.toLowerCase() != 'upi') return null;

      final pa = uri.queryParameters['pa']; // Payee VPA
      final pn = uri.queryParameters['pn'] ?? 'Payee'; // Payee name
      final amStr = uri.queryParameters['am']; // Amount
      final tn = uri.queryParameters['tn']; // Note
      final tr = uri.queryParameters['tr']; // Txn Ref
      final mc = uri.queryParameters['mc']; // Merchant code

      if (pa == null || pa.isEmpty) return null;

      double? amount;
      if (amStr != null) {
        amount = double.tryParse(amStr);
      }

      return UpiPaymentDetails(
        payeeUpiId: pa,
        payeeName: pn,
        amount: amount,
        note: tn,
        transactionRef: tr,
        merchantCode: mc,
      );
    } catch (e) {
      return null;
    }
  }

  /// Constructs the standard UPI Intent URL
  static String buildUpiUri({
    required String payeeUpiId,
    required String payeeName,
    required double amount,
    String? note,
    String? transactionRef,
  }) {
    final tr = transactionRef ?? 'FP${DateTime.now().millisecondsSinceEpoch}';
    final queryParams = {
      'pa': payeeUpiId,
      'pn': payeeName,
      'am': amount.toStringAsFixed(2),
      'cu': 'INR',
      'tr': tr,
      if (note != null && note.isNotEmpty) 'tn': note,
    };

    final uri = Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: queryParams,
    );

    return uri.toString();
  }

  /// Attempts to launch UPI Intent on Android
  static Future<bool> launchUpiIntent(String upiUri) async {
    final uri = Uri.parse(upiUri);
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Simulates realistic UPI scenarios for development and manual testing
  /// matching all states in PRD Section 7.1 and error conditions in Section 13.
  static Future<Map<String, dynamic>> simulatePayment({
    required double amount,
    required String payeeName,
    required String payeeUpiId,
    String? forcedOutcome, // 'success', 'insufficient_funds', 'wrong_pin', 'pending', 'server_down', 'refund_expected', 'cancelled'
  }) async {
    // Realistic network delay
    await Future.delayed(const Duration(milliseconds: 1400));

    final outcome = forcedOutcome ?? 'success';
    final ref = 'UPI${Random().nextInt(899999) + 100000}';
    final txnId = 'FP${DateTime.now().millisecondsSinceEpoch}';

    switch (outcome) {
      case 'success':
        return {
          'status': TransactionStatus.success,
          'approvalRefNo': ref,
          'upiTxnId': txnId,
          'failureReason': null,
        };
      case 'wrong_pin':
        return {
          'status': TransactionStatus.failed,
          'approvalRefNo': null,
          'upiTxnId': txnId,
          'failureReason': 'Incorrect UPI PIN entered. No money was deducted.',
        };
      case 'insufficient_funds':
        return {
          'status': TransactionStatus.failed,
          'approvalRefNo': null,
          'upiTxnId': txnId,
          'failureReason': 'Insufficient balance in your bank account. No money was deducted.',
        };
      case 'server_down':
      case 'pending':
        return {
          'status': TransactionStatus.pending,
          'approvalRefNo': null,
          'upiTxnId': txnId,
          'failureReason': 'Bank server not responding. Status is pending.',
        };
      case 'refund_expected':
        return {
          'status': TransactionStatus.failedAmountDeducted,
          'approvalRefNo': ref,
          'upiTxnId': txnId,
          'failureReason': 'Debited from bank but rejected by receiver bank.',
        };
      case 'cancelled':
        return {
          'status': TransactionStatus.cancelled,
          'approvalRefNo': null,
          'upiTxnId': txnId,
          'failureReason': 'User cancelled payment.',
        };
      default:
        return {
          'status': TransactionStatus.success,
          'approvalRefNo': ref,
          'upiTxnId': txnId,
          'failureReason': null,
        };
    }
  }
}
