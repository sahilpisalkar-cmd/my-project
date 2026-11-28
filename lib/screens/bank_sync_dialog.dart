import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ledger_entry.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class BankSyncDialog extends StatefulWidget {
  final StorageService storage;

  const BankSyncDialog({Key? key, required this.storage}) : super(key: key);

  @override
  State<BankSyncDialog> createState() => _BankSyncDialogState();
}

class _BankSyncDialogState extends State<BankSyncDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _syncBalanceController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _syncBalanceController = TextEditingController(
      text: widget.storage.calculateAvailableBalance().toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _syncBalanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final dateFormat = DateFormat('dd MMM, hh:mm a');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 560),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.sync_rounded, color: AppColors.primaryBlue),
                      SizedBox(width: 8),
                      Text(
                        'Bank Balance & Ledger',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Tabs
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primaryBlue,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppColors.primaryBlue,
              tabs: const [
                Tab(text: 'Sync Balance'),
                Tab(text: 'Ledger Audit Trail'),
              ],
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Sync Balance
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F7FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tracked Balance Breakdown',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryBlue),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '• Opening Balance: ${currency.format(widget.storage.openingBalance)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                '• On-Hold (Pending): ${currency.format(widget.storage.calculateOnHoldAmount())}',
                                style: const TextStyle(fontSize: 12, color: Color(0xFFE65100)),
                              ),
                              Text(
                                '• Current Available: ${currency.format(widget.storage.calculateAvailableBalance())}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Correct Any Balance Drift:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Enter the actual balance shown in your official bank app. FastPay will adjust its opening balance & log an audit trail entry.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _syncBalanceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          decoration: const InputDecoration(
                            prefixText: '₹ ',
                            hintText: 'Enter real bank balance',
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          onPressed: () async {
                            final val = double.tryParse(_syncBalanceController.text.trim());
                            if (val != null && val >= 0) {
                              await widget.storage.updateSettings(openingBalance: val);
                              if (mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Balance synced and recorded in ledger.')),
                                );
                              }
                            }
                          },
                          child: const Text('Update & Sync Balance'),
                        ),
                      ],
                    ),
                  ),

                  // Tab 2: Ledger Audit Trail
                  ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.storage.ledgerEntries.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 12),
                    itemBuilder: (ctx, i) {
                      final item = widget.storage.ledgerEntries[i];
                      Color tagColor;
                      switch (item.entryType) {
                        case LedgerEntryType.debit:
                          tagColor = AppColors.failed;
                          break;
                        case LedgerEntryType.hold:
                          tagColor = const Color(0xFFF9A825);
                          break;
                        case LedgerEntryType.release:
                        case LedgerEntryType.credit:
                          tagColor = AppColors.success;
                          break;
                        case LedgerEntryType.manualAdjust:
                          tagColor = AppColors.primaryBlue;
                          break;
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: tagColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.entryType.name.toUpperCase(),
                              style: TextStyle(color: tagColor, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.description ?? 'Ledger adjustment',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  dateFormat.format(item.timestamp),
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${item.entryType == LedgerEntryType.debit || item.entryType == LedgerEntryType.hold ? '-' : '+'}${currency.format(item.amount)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: tagColor,
                                ),
                              ),
                              Text(
                                'Run: ${currency.format(item.runningBalance)}',
                                style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
