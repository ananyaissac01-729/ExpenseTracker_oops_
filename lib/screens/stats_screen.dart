import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/widgets/bordered_container.dart';

class StatsScreen extends StatefulWidget {
  final List<Expense> expenses;

  const StatsScreen({super.key, required this.expenses});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isYearlyView = false; // Toggle between monthly and yearly breakdown

  // 1. FILTER LOGIC: Separates spending from income for accurate charts
  List<Expense> get _filteredExpenses {
    return widget.expenses.where((exp) {
      bool matchesYear = exp.date.year == _selectedDate.year;
      bool matchesMonth = exp.date.month == _selectedDate.month;
      
      // We only show "Expenses" (not income) in the pie chart
      if (_isYearlyView) {
        return matchesYear && !exp.category.isIncome;
      } else {
        return matchesYear && matchesMonth && !exp.category.isIncome;
      }
    }).toList();
  }

  // 2. MATH LOGIC: Calculates totals for the breakdown
  Map<ExpenseCategory, int> get _categoryTotals {
    final Map<ExpenseCategory, int> totals = {};
    for (var exp in _filteredExpenses) {
      totals[exp.category] = (totals[exp.category] ?? 0) + exp.amount;
    }
    return totals;
  }

  int get _totalSpending => _filteredExpenses.fold(0, (sum, exp) => sum + exp.amount);

  int get _totalReceived => widget.expenses
      .where((e) =>
          e.category.isIncome &&
          e.date.year == _selectedDate.year &&
          (_isYearlyView || e.date.month == _selectedDate.month))
      .fold(0, (sum, e) => sum + e.amount);

  // 3. NET SAVINGS: Income - Expenses
  int get _netBalance {
    int income = 0;
    int spent = 0;
    final periodData = widget.expenses.where((e) {
      if (_isYearlyView) return e.date.year == _selectedDate.year;
      return e.date.year == _selectedDate.year && e.date.month == _selectedDate.month;
    });

    for (var e in periodData) {
      if (e.category.isIncome) income += e.amount;
      else spent += e.amount;
    }
    return income - spent;
  }

  // 4. NAVIGATION HELPERS
  void _showYearPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Select Year"),
        content: SizedBox(
          width: 300, height: 300,
          child: YearPicker(
            firstDate: DateTime(2026, 6, 1), // Starts June 2026
            lastDate: DateTime.now(),        // Cannot go to the future
            selectedDate: _selectedDate,
            onChanged: (DateTime dateTime) {
              setState(() => _selectedDate = DateTime(dateTime.year, _selectedDate.month));
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryTotals = _categoryTotals;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER WITH QUICK NAVIGATION
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildNavBtn(Icons.chevron_left, () {
                  setState(() => _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1));
                }),
                GestureDetector(
                  onTap: _showYearPicker,
                  child: Column(
                    children: [
                      Text(_isYearlyView ? 'Yearly View' : 'Monthly View', 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      Text(
                        _isYearlyView ? '${_selectedDate.year}' : DateFormat('MMMM yyyy').format(_selectedDate),
                        style: const TextStyle(color: AppColors.grayText, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                _buildNavBtn(Icons.chevron_right, () {
                  // Prevent going into the future
                  if (_selectedDate.month < DateTime.now().month || _selectedDate.year < DateTime.now().year) {
                    setState(() => _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1));
                  }
                }),
              ],
            ),
            
            const SizedBox(height: 16),

            // TOGGLE SWITCH (Month vs Year)
            Center(
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Month'), icon: Icon(Icons.calendar_view_month)),
                  ButtonSegment(value: true, label: Text('Year'), icon: Icon(Icons.calendar_today)),
                ],
                selected: {_isYearlyView},
                onSelectionChanged: (val) => setState(() => _isYearlyView = val.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.lime,
                  selectedForegroundColor: AppColors.black,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // NET BALANCE CARD
            BorderedContainer(
              backgroundColor: _netBalance >= 0 ? AppColors.pastelGreen : AppColors.pastelPink,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_netBalance >= 0 ? 'Net Savings 💰' : 'Overspent ⚠️', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('₹${_netBalance.abs()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // RECEIVED AND SPENT
            BorderedContainer(
              backgroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('Received: ₹$_totalReceived',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF2E7D32))),
                    Text('Spent: ₹$_totalSpending',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.red)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // CHART CARD
            BorderedContainer(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(_isYearlyView ? 'Annual Spending' : 'Monthly Spending', 
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 200,
                    child: _filteredExpenses.isEmpty
                        ? const Center(child: Text('No spending records 🌴'))
                        : Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(PieChartData(
                                sectionsSpace: 3,
                                centerSpaceRadius: 60,
                                sections: _buildSections(categoryTotals),
                              )),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Spent', style: TextStyle(fontSize: 12, color: AppColors.grayText)),
                                  Text('₹$_totalSpending', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // CATEGORY LIST BREAKDOWN
            const Text('Categories', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...categoryTotals.entries.map((entry) => _buildCategoryRow(entry)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildNavBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: BorderedContainer(
        padding: const EdgeInsets.all(8), 
        borderRadius: 12, 
        borderWidth: 2, 
        hasShadow: false, 
        child: Icon(icon, size: 20)
      ),
    );
  }

  Widget _buildCategoryRow(MapEntry<ExpenseCategory, int> entry) {
    final percentage = _totalSpending > 0 ? (entry.value / _totalSpending * 100) : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: BorderedContainer(
        borderWidth: 2, padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(backgroundColor: entry.key.color, radius: 18, child: Text(entry.key.emoji)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('₹${entry.value}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: percentage / 100, 
                    backgroundColor: AppColors.background, 
                    color: entry.key.color, 
                    minHeight: 6
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildSections(Map<ExpenseCategory, int> totals) {
  return totals.entries.map((entry) {
    return PieChartSectionData(
      value: entry.value.toDouble(),
      color: entry.key.color,
      radius: 25,
      showTitle: false, 
      // This thick black border is the secret to Neo-brutalism
      borderSide: const BorderSide(color: AppColors.black, width: 2),
    );
  }).toList();
}
}