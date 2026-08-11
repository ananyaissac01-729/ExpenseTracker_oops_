import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/screens/home_screen.dart';
import 'package:oops/screens/stats_screen.dart';
import 'package:oops/screens/profile_screen.dart';
import 'package:oops/services/gpay_scanner.dart';
import 'package:oops/services/firestore_service.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final PageController _pageController = PageController();
  final GPayScanner _scanner = GPayScanner();
  final FirestoreService _firestore = FirestoreService();
  
  static const _channel = MethodChannel('app.spendr/share');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkForSharedImage();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanner.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkForSharedImage();
    }
  }

  Future<void> _checkForSharedImage() async {
    try {
      final String? imagePath = await _channel.invokeMethod('getSharedImage');
      if (imagePath != null && mounted) {
        _processSharedImage(File(imagePath));
      }
    } catch (e) {
      debugPrint('Error checking shared image: $e');
    }
  }

  void _processSharedImage(File imageFile) async {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(40),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.black, strokeWidth: 3),
            SizedBox(height: 16),
            Text(
              'Analyzing Payment... 📸',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.black),
            ),
          ],
        ),
      ),
    );

    final result = await _scanner.scanImage(imageFile);

    if (mounted) Navigator.pop(context);

    if (result != null && mounted) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => _ScannedResultSheet(
          result: result,
          imageFile: imageFile,
          onSave: _addExpense,
        ),
      );
    }
  }

  void _addExpense(Expense expense) {
    _firestore.saveExpense(expense); // Saved to Firestore
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Expense>>(
      stream: _firestore.expenses,
      builder: (context, snapshot) {
        final List<Expense> currentExpenses = snapshot.data ?? [];

        return Scaffold(
          backgroundColor: AppColors.background,
          body: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            children: [
              HomeScreen(onExpenseAdded: _addExpense),
              StatsScreen(expenses: currentExpenses),
              ProfileScreen(expenses: currentExpenses),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.black, width: 3)),
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() => _currentIndex = index);
                _pageController.animateToPage(
                  index, 
                  duration: const Duration(milliseconds: 300), 
                  curve: Curves.easeInOut
                );
              },
              backgroundColor: AppColors.white,
              selectedItemColor: AppColors.black,
              unselectedItemColor: AppColors.grayText,
              showSelectedLabels: false,
              showUnselectedLabels: false,
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              items: [
                _buildNavItem(0, '🏠', AppColors.pastelGreen),
                _buildNavItem(1, '📊', AppColors.pastelBlue),
                _buildNavItem(2, '👤', AppColors.pastelPurple),
              ],
            ),
          ),
        );
      },
    );
  }

  BottomNavigationBarItem _buildNavItem(int index, String emoji, Color activeColor) {
    return BottomNavigationBarItem(
      icon: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _currentIndex == index ? activeColor : Colors.transparent,
          border: _currentIndex == index ? Border.all(color: AppColors.black, width: 2) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 16)),
      ),
      label: '',
    );
  }
}

class _ScannedResultSheet extends StatefulWidget {
  final GPayScanResult result;
  final File imageFile;
  final Function(Expense) onSave;

  const _ScannedResultSheet({
    required this.result,
    required this.imageFile,
    required this.onSave,
  });

  @override
  State<_ScannedResultSheet> createState() => _ScannedResultSheetState();
}

class _ScannedResultSheetState extends State<_ScannedResultSheet> {
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  ExpenseCategory _selectedCategory = ExpenseCategory.food;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.result.receiver ?? '');
    _amountController = TextEditingController(text: widget.result.amount?.toString() ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.black, width: 3),
          left: BorderSide(color: AppColors.black, width: 3),
          right: BorderSide(color: AppColors.black, width: 3),
        ),
      ),
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 30,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Verify Details 🔎', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(controller: _titleController, decoration: const InputDecoration(labelText: 'Paid to')),
            const SizedBox(height: 16),
            TextField(controller: _amountController, decoration: const InputDecoration(labelText: 'Amount'), keyboardType: TextInputType.number),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final expense = Expense(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: _titleController.text,
                  amount: int.tryParse(_amountController.text) ?? 0,
                  category: _selectedCategory,
                  date: widget.result.date, 
                );
                widget.onSave(expense);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: AppColors.black),
              child: const Text('Save to Cloud 🚀'),
            ),
          ],
        ),
      ),
    );
  }
}