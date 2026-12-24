import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/screens/home_screen.dart';
import 'package:oops/screens/stats_screen.dart';
import 'package:oops/screens/profile_screen.dart';
import 'package:oops/services/gpay_scanner.dart';
import 'package:oops/services/payment_parser.dart';
import 'package:oops/widgets/direction_picker.dart';
import 'package:oops/services/firestore_service.dart';
import 'package:oops/services/storage_service.dart';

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
  late final Stream<List<Expense>> _expenseStream = _firestore.expenses;
  
  static const _channel = MethodChannel('app.spendr/share');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkForSharedImage();
    _uploadOldEntries();
  }

  // Entries saved only on the phone by earlier versions are copied to the cloud once.
  Future<void> _uploadOldEntries() async {
    try {
      final storage = StorageService();
      for (final expense in await storage.loadExpenses()) {
        await _firestore.saveExpense(expense);
      }
      await storage.markUploaded();
    } catch (e) {
      debugPrint('Upload of old entries failed, will retry next launch: $e');
    }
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
    final messenger = ScaffoldMessenger.of(context);
    _firestore.saveExpense(expense).then((_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Backed up successfully ☁️')),
      );
    }).catchError((Object e) {
      messenger.showSnackBar(SnackBar(content: Text('Backup failed: $e')));
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Expense>>(
      stream: _expenseStream,
      builder: (context, snapshot) {
        final List<Expense> currentExpenses = snapshot.data ?? [];

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load from the cloud:\n${snapshot.error}', textAlign: TextAlign.center),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          body: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            children: [
              HomeScreen(
                expenses: currentExpenses,
                onAdd: _addExpense,
                onDelete: _firestore.deleteExpense,
              ),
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
    if (widget.result.direction == PaymentDirection.received) {
      _selectedCategory = ExpenseCategory.received;
    }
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
            TextField(controller: _titleController, decoration: InputDecoration(labelText: _selectedCategory.isIncome ? 'Received from' : 'Paid to')),
            const SizedBox(height: 16),
            TextField(controller: _amountController, decoration: const InputDecoration(labelText: 'Amount'), keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            DirectionPicker(
              selected: _selectedCategory,
              onChanged: (cat) => setState(() => _selectedCategory = cat),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                final expense = Expense(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: _titleController.text,
                  amount: double.tryParse(_amountController.text.replaceAll(',', ''))?.round() ?? 0,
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