import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../models/biller.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';
import 'confirm_payment_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _statusFilter;

  final List<String> _recentSearches = ['Coffee', 'Airtel', 'Groceries', 'HDFC'];

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);

    // Search transactions
    final matchingTransactions = storage.transactions.where((t) {
      if (_statusFilter != null) {
        if (_statusFilter == 'Success' && t.status != TransactionStatus.success) return false;
        if (_statusFilter == 'Pending' && t.status != TransactionStatus.pending) return false;
        if (_statusFilter == 'Failed' &&
            t.status != TransactionStatus.failed &&
            t.status != TransactionStatus.failedAmountDeducted) return false;
      }

      if (_query.isEmpty) return _statusFilter != null;

      final q = _query.toLowerCase();
      final inPayee = t.payeeName.toLowerCase().contains(q);
      final inUpi = t.payeeUpiId.toLowerCase().contains(q);
      final inAmount = t.amount.toString().contains(q);
      final inRef = (t.approvalRefNo ?? '').toLowerCase().contains(q) ||
          (t.upiTxnId ?? '').toLowerCase().contains(q);
      final inNote = t.note.toLowerCase().contains(q);

      return inPayee || inUpi || inAmount || inRef || inNote;
    }).toList();

    // Search billers & contacts
    final matchingBillers = storage.billers.where((b) {
      if (_query.isEmpty) return false;
      final q = _query.toLowerCase();
      return b.name.toLowerCase().contains(q) ||
          b.upiId.toLowerCase().contains(q) ||
          b.accountNumber.contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Search FastPay'),
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Input Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              decoration: InputDecoration(
                hintText: 'Search by payee, UPI ID, amount, note...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                setState(() {
                  _query = val.trim();
                });
              },
            ),
          ),

          // Quick Filter Chips (FR-SR-2)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text('Filter: ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 4),
                  ...['Success', 'Pending', 'Failed'].map((status) {
                    final isSel = _statusFilter == status;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(status),
                        selected: isSel,
                        onSelected: (val) {
                          setState(() {
                            _statusFilter = val ? status : null;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),

          // Recent Searches if query is empty and no filter
          if (_query.isEmpty && _statusFilter == null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Recent Searches',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: _recentSearches.map((term) {
                return Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 8),
                  child: ActionChip(
                    avatar: const Icon(Icons.history, size: 14, color: Colors.grey),
                    label: Text(term),
                    onPressed: () {
                      _searchController.text = term;
                      setState(() => _query = term);
                    },
                  ),
                );
              }).toList(),
            ),
            const Divider(height: 24),
          ],

          // Search Results
          Expanded(
            child: (_query.isNotEmpty || _statusFilter != null) &&
                    matchingTransactions.isEmpty &&
                    matchingBillers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 54, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        const Text(
                          'No results found.',
                          style: TextStyle(color: Colors.grey, fontSize: 15),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      // Saved Billers / Contacts match
                      if (matchingBillers.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            'Contacts & Saved Billers',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                        ),
                        ...matchingBillers.map((b) => ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.primaryBlueLight,
                                child: Icon(Icons.person, color: AppColors.primaryBlue),
                              ),
                              title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(b.upiId),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  minimumSize: const Size(60, 32),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (ctx) => ConfirmPaymentScreen(
                                        payeeName: b.name,
                                        payeeUpiId: b.upiId,
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Pay'),
                              ),
                            )),
                        const Divider(height: 24),
                      ],

                      // Transactions match
                      if (matchingTransactions.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            'Transactions',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey),
                          ),
                        ),
                        ...matchingTransactions.map((t) => TransactionTile(transaction: t)).toList(),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
