import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _selectedStatus = 'All';
  String _selectedCategory = 'All';

  final List<String> _statusOptions = ['All', 'Success', 'Pending', 'Failed', 'Cancelled'];
  final List<String> _categoryOptions = ['All', 'EMI', 'Rent', 'Food', 'Recharge', 'Other'];

  void _showEditSalaryDialog(BuildContext context, StorageService storage) {
    final controller = TextEditingController(text: storage.monthlySalary.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.account_balance_wallet_rounded, color: AppColors.primaryBlue),
            SizedBox(width: 8),
            Text('Set Monthly Salary / Income'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your monthly salary to track how much you spend in EMI, Rent, Food, and other categories:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
              decoration: const InputDecoration(
                prefixText: '₹ ',
                hintText: 'e.g. 65000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(controller.text.trim());
              if (val != null && val > 0) {
                storage.updateMonthlySalary(val);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save Salary'),
          ),
        ],
      ),
    );
  }

  List<FastPayTransaction> _applyFilters(List<FastPayTransaction> list) {
    return list.where((t) {
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'Success' && t.status != TransactionStatus.success) return false;
        if (_selectedStatus == 'Pending' && t.status != TransactionStatus.pending) return false;
        if (_selectedStatus == 'Failed' &&
            t.status != TransactionStatus.failed &&
            t.status != TransactionStatus.failedAmountDeducted) return false;
        if (_selectedStatus == 'Cancelled' && t.status != TransactionStatus.cancelled) return false;
      }

      if (_selectedCategory != 'All') {
        if (_selectedCategory == 'EMI' && t.expenseCategory != ExpenseCategory.emi) return false;
        if (_selectedCategory == 'Rent' && t.expenseCategory != ExpenseCategory.rent) return false;
        if (_selectedCategory == 'Food' && t.expenseCategory != ExpenseCategory.food) return false;
        if (_selectedCategory == 'Recharge' && t.expenseCategory != ExpenseCategory.recharge) return false;
        if (_selectedCategory == 'Other' &&
            t.expenseCategory != ExpenseCategory.shopping &&
            t.expenseCategory != ExpenseCategory.other) return false;
      }

      return true;
    }).toList();
  }

  Map<String, List<FastPayTransaction>> _groupByDate(List<FastPayTransaction> txns) {
    final Map<String, List<FastPayTransaction>> map = {};
    final dateFormat = DateFormat('EEEE, dd MMMM yyyy');
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));

    for (var txn in txns) {
      String key;
      if (txn.createdAt.year == today.year &&
          txn.createdAt.month == today.month &&
          txn.createdAt.day == today.day) {
        key = 'Today';
      } else if (txn.createdAt.year == yesterday.year &&
          txn.createdAt.month == yesterday.month &&
          txn.createdAt.day == yesterday.day) {
        key = 'Yesterday';
      } else {
        key = dateFormat.format(txn.createdAt);
      }

      if (!map.containsKey(key)) {
        map[key] = [];
      }
      map[key]!.add(txn);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final filtered = _applyFilters(storage.transactions);
    final grouped = _groupByDate(filtered);

    // Expense Tracking Calculations
    final salary = storage.monthlySalary;
    final totalSpent = storage.calculateTotalMonthlyExpenses();
    final remainingSalary = salary - totalSpent;
    final percentSpent = salary > 0 ? (totalSpent / salary).clamp(0.0, 1.0) : 0.0;
    final expensesByCategory = storage.calculateMonthlyExpensesByCategory();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('History & Expense Tracker'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Export CSV',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Transactions exported to FastPay_Ledger.csv')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- AESTHETIC CIRCLE EXPENSE TRACKER CARD ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // The Circular Expense Ring
                    Center(
                      child: SizedBox(
                        width: 190,
                        height: 190,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(190, 190),
                              painter: ExpenseCirclePainter(
                                salary: salary,
                                expensesByCategory: expensesByCategory,
                              ),
                            ),
                            // Center of circle: strictly JUST INCOME (no writing, minimum clutter)
                            InkWell(
                              onTap: () => _showEditSalaryDialog(context, storage),
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                child: Text(
                                  currency.format(salary),
                                  style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Minimal aesthetic stats row: Spent vs Left
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${currency.format(totalSpent)} spent',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('·', style: TextStyle(color: Color(0xFFCBD5E1), fontWeight: FontWeight.bold)),
                        ),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${currency.format(remainingSalary.clamp(0.0, double.infinity))} left',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Minimal category dot chips (clickable filters)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildMinimalCategoryChip(
                          label: 'EMI',
                          amount: expensesByCategory[ExpenseCategory.emi] ?? 0.0,
                          dotColor: const Color(0xFF8B5CF6),
                          categoryKey: 'EMI',
                          currency: currency,
                        ),
                        _buildMinimalCategoryChip(
                          label: 'Rent',
                          amount: expensesByCategory[ExpenseCategory.rent] ?? 0.0,
                          dotColor: const Color(0xFFF97316),
                          categoryKey: 'Rent',
                          currency: currency,
                        ),
                        _buildMinimalCategoryChip(
                          label: 'Food',
                          amount: expensesByCategory[ExpenseCategory.food] ?? 0.0,
                          dotColor: const Color(0xFF10B981),
                          categoryKey: 'Food',
                          currency: currency,
                        ),
                        _buildMinimalCategoryChip(
                          label: 'Recharge',
                          amount: expensesByCategory[ExpenseCategory.recharge] ?? 0.0,
                          dotColor: const Color(0xFF06B6D4),
                          categoryKey: 'Recharge',
                          currency: currency,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Filter Chips Section
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filter Transactions:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 6),
                  // Status Filter
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _statusOptions.map((status) {
                        final isSelected = _selectedStatus == status;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(status),
                            selected: isSelected,
                            selectedColor: AppColors.primaryBlueLight,
                            labelStyle: TextStyle(
                              color: isSelected ? AppColors.primaryBlue : Colors.grey.shade700,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _selectedStatus = status);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Category Filter
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categoryOptions.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: isSelected,
                            selectedColor: const Color(0xFFE8F5E9),
                            labelStyle: TextStyle(
                              color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade700,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12,
                            ),
                            onSelected: (val) {
                              if (val) setState(() => _selectedCategory = cat);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Grouped Transaction List
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.filter_list_off_rounded, size: 54, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text(
                        'No matching transactions found',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...grouped.keys.map((dateGroup) {
                final items = grouped[dateGroup]!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                      child: Text(
                        dateGroup,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    ...items.map((txn) => TransactionTile(transaction: txn)).toList(),
                  ],
                );
              }).toList(),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalCategoryChip({
    required String label,
    required double amount,
    required Color dotColor,
    required String categoryKey,
    required NumberFormat currency,
  }) {
    final isSelected = _selectedCategory == categoryKey;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedCategory = isSelected ? 'All' : categoryKey;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEEF2F6) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '$label ${currency.format(amount)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the circular expense ring tracker.
/// Shows how much has been spent along the circular ring perimeter.
class ExpenseCirclePainter extends CustomPainter {
  final double salary;
  final Map<ExpenseCategory, double> expensesByCategory;

  ExpenseCirclePainter({
    required this.salary,
    required this.expensesByCategory,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 24) / 2;
    const strokeWidth = 13.0;

    // 1. Draw subtle background track (representing 100% total income)
    final trackPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (salary <= 0) return;

    // 2. Category colors for the spent arcs
    final categoryColors = {
      ExpenseCategory.rent: const Color(0xFFF97316),
      ExpenseCategory.emi: const Color(0xFF8B5CF6),
      ExpenseCategory.food: const Color(0xFF10B981),
      ExpenseCategory.recharge: const Color(0xFF06B6D4),
      ExpenseCategory.shopping: const Color(0xFFEC4899),
      ExpenseCategory.other: const Color(0xFF64748B),
    };

    final rect = Rect.fromCircle(center: center, radius: radius);
    double startAngle = -3.141592653589793 / 2; // 12 o'clock
    const twoPi = 2 * 3.141592653589793;

    final categoriesWithExpenses = expensesByCategory.entries
        .where((e) => e.value > 0)
        .toList();

    for (final entry in categoriesWithExpenses) {
      final sweepAngle = (entry.value / salary) * twoPi;
      if (sweepAngle <= 0.01) continue;

      // Small visual gap angle between multiple segments for clean aesthetic
      final gapAngle = categoriesWithExpenses.length > 1 ? 0.05 : 0.0;
      final visibleSweep = (sweepAngle - gapAngle).clamp(0.01, twoPi);

      final paint = Paint()
        ..color = categoryColors[entry.key] ?? const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, visibleSweep, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant ExpenseCirclePainter oldDelegate) {
    return oldDelegate.salary != salary ||
        oldDelegate.expensesByCategory != expensesByCategory;
  }
}
