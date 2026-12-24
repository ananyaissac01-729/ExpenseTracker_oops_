import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/widgets/bordered_container.dart';
import 'package:oops/widgets/category_pill.dart';
import 'package:oops/widgets/expense_card.dart';
import 'package:oops/widgets/total_card.dart';
import 'package:oops/widgets/fab_button.dart';
import 'package:oops/widgets/add_expense_sheet.dart';
import 'package:oops/widgets/doodle_decorations.dart';
import 'package:oops/widgets/scan_expense_sheet.dart';

class HomeScreen extends StatefulWidget {
  final List<Expense> expenses;
  final ValueChanged<Expense> onAdd;
  final ValueChanged<String> onDelete;

  const HomeScreen({super.key, required this.expenses, required this.onAdd, required this.onDelete});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Swiped-away items are hidden at once, before the cloud list updates.
  final Set<String> _deletedIds = {};
  List<Expense> get _expenses => widget.expenses.where((e) => !_deletedIds.contains(e.id)).toList();
  
  int get _monthSpent => _expenses
      .where((e) =>
          !e.category.isIncome &&
          e.date.year == _selectedDay.year &&
          e.date.month == _selectedDay.month)
      .fold(0, (sum, e) => sum + e.amount);

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  bool _showCalendar = false;
  ExpenseCategory? _selectedFilter;

  // 1. FILTER: Show entries for the specific selected day only
  List<Expense> get _filteredExpenses {
    var dayList = _expenses.where((exp) => isSameDay(exp.date, _selectedDay)).toList();
    if (_selectedFilter != null) {
      dayList = dayList.where((exp) => exp.category == _selectedFilter).toList();
    }
    return dayList;
  }

  // Money left at the end of the selected day
  int get _balance {
    final day = DateUtils.dateOnly(_selectedDay);
    return _expenses
        .where((e) => !DateUtils.dateOnly(e.date).isAfter(day))
        .fold(0, (sum, e) => sum + (e.category.isIncome ? e.amount : -e.amount));
  }

  void _changeDay(int days) {
    setState(() {
      _selectedDay = _selectedDay.add(Duration(days: days));
      _focusedDay = _selectedDay;
    });
  }

  void _deleteExpense(String id) {
    setState(() => _deletedIds.add(id));
    widget.onDelete(id);
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return '☀️ Good Morning';
    if (hour < 17) return '🌤️ Good Afternoon';
    if (hour < 21) return '🌜 Good Evening';
    return '🌙 Good Night';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // HEADER SECTION
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_getGreeting(), style: const TextStyle(fontSize: 14, color: AppColors.grayText, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  // Quick Yesterday Button
                                  GestureDetector(onTap: () => _changeDay(-1), child: const Icon(Icons.chevron_left, size: 28)),
                                  const SizedBox(width: 8),
                                  Text(
                                    isSameDay(_selectedDay, DateTime.now()) ? 'Today' : DateFormat('dd MMM').format(_selectedDay),
                                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.black),
                                  ),
                                  const SizedBox(width: 8),
                                  // Quick Tomorrow Button
                                  GestureDetector(onTap: () => _changeDay(1), child: const Icon(Icons.chevron_right, size: 28)),
                                ],
                              ),
                            ],
                          ),
                          // CALENDAR TOGGLE
                          GestureDetector(
                            onTap: () => setState(() => _showCalendar = !_showCalendar),
                            child: BorderedContainer(
                              padding: const EdgeInsets.all(10), borderRadius: 12, borderWidth: 2,
                              backgroundColor: _showCalendar ? AppColors.lime : AppColors.white,
                              child: const Text('🗓️', style: TextStyle(fontSize: 20)),
                            ),
                          ),
                        ],
                      ),
                      
                      // 3. THE "DRAWER" CALENDAR (Swipe up to close)
                      if (_showCalendar)
                        GestureDetector(
                          onVerticalDragUpdate: (details) {
                            if (details.delta.dy < -10) setState(() => _showCalendar = false);
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(top: 15),
                            child: BorderedContainer(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                children: [
                                  TableCalendar(
                                    firstDay: DateTime(2026, 6, 1), // Starts June 2026
                                    lastDay: DateTime.now(),
                                    focusedDay: _focusedDay,
                                    calendarFormat: CalendarFormat.month,
                                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                                    onDaySelected: (selectedDay, focusedDay) {
                                      setState(() {
                                        _selectedDay = selectedDay;
                                        _focusedDay = focusedDay;
                                        _showCalendar = false;
                                      });
                                    },
                                    headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                                    calendarStyle: const CalendarStyle(
                                      todayDecoration: BoxDecoration(color: AppColors.pastelBlue, shape: BoxShape.circle),
                                      selectedDecoration: BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                                      selectedTextStyle: TextStyle(color: AppColors.black, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  // Pull handle to indicate swipe
                                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                                ],
                              ),
                            ),
                          ),
                        ),

                      const SizedBox(height: 20),
                      // TOTAL CARD: Displays the calculated Balance
                      if (!_showCalendar)
                      TotalCard(
                        totalAmount: _balance, 
                        label: isSameDay(_selectedDay, DateTime.now())
                        ? "Current Balance"
                        : "Balance on ${DateFormat('d MMM').format(_selectedDay)}",
                        transactionCount: _filteredExpenses.length,
                        monthSpent: _monthSpent,
                      ),
                    ],
                  ),
                ),

                // CONTENT AREA (List of Transactions)
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      border: Border(top: BorderSide(color: AppColors.black, width: 3)),
                    ),
                    child: Column(
                      children: [
                        _buildCategoryFilter(),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _filteredExpenses.isEmpty
                              ? _buildEmptyState()
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  itemCount: _filteredExpenses.length,
                                  itemBuilder: (ctx, index) {
                                    final exp = _filteredExpenses[index];
                                    return _DismissibleExpense(
                                      exp: exp,
                                      onDelete: () => _deleteExpense(exp.id),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const DoodleDecorations(),
          ],
        ),
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _ScanFab(onTap: () => _showScanSheet(context)),
          const SizedBox(width: 12),
          FabButton(onPressed: () => _showAddSheet(context)),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          _FilterChip(
            label: '🔥 All',
            isSelected: _selectedFilter == null,
            onTap: () => setState(() => _selectedFilter = null),
          ),
          ...ExpenseCategory.values.map((cat) => Padding(
            padding: const EdgeInsets.only(left: 8),
            child: CategoryPill(
              category: cat,
              isSelected: _selectedFilter == cat,
              onTap: () => setState(() => _selectedFilter = cat),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('🌴', style: TextStyle(fontSize: 48)),
          SizedBox(height: 12),
          Text('Nothing logged for this day!', style: TextStyle(fontSize: 16, color: AppColors.grayText, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddExpenseSheet(onAdd: widget.onAdd),
    );
  }

  void _showScanSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ScanExpenseSheet(onAdd: widget.onAdd),
    );
  }
}

// Sub-widgets
class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.isSelected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: BorderedContainer(
        backgroundColor: isSelected ? AppColors.lime : AppColors.white,
        borderRadius: 20, borderWidth: 2, hasShadow: isSelected,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _DismissibleExpense extends StatelessWidget {
  final Expense exp;
  final VoidCallback onDelete;
  const _DismissibleExpense({required this.exp, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(exp.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.black, width: 2)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ExpenseCard(expense: exp),
      ),
    );
  }
}

class _ScanFab extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanFab({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50, height: 50,
        decoration: BoxDecoration(
          color: AppColors.pastelBlue,
          border: Border.all(color: AppColors.black, width: 3),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: AppColors.black, offset: Offset(3, 3))],
        ),
        child: const Center(child: Text('📸', style: TextStyle(fontSize: 22))),
      ),
    );
  }
}
