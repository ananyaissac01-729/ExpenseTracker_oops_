import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/widgets/bordered_container.dart';
import 'package:oops/widgets/category_pill.dart';

class AddExpenseSheet extends StatefulWidget {
  final Function(Expense) onAdd;
  const AddExpenseSheet({super.key, required this.onAdd});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  ExpenseCategory _selectedCategory = ExpenseCategory.food;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
  if (_titleController.text.isEmpty || _amountController.text.isEmpty) return;
  final expense = Expense(
    id: DateTime.now().millisecondsSinceEpoch.toString(),
    title: _titleController.text,
    amount: int.tryParse(_amountController.text) ?? 0, // Parse as INT
    category: _selectedCategory,
    date: DateTime.now(),
  );
  widget.onAdd(expense);
  Navigator.pop(context);
}

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.grayText, fontWeight: FontWeight.w400),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.black, width: 2)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.black, width: 2)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.black, width: 3)),
    );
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
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 30),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: AppColors.grayText.withOpacity(0.3), borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Add Expense ✨', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.black)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: AppColors.black)),
              ],
            ),
            const SizedBox(height: 24),
            const Text('What did you spend on?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(controller: _titleController, decoration: _inputDecoration('e.g. Coffee')),
            const SizedBox(height: 20),
            const Text('How much?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(controller: _amountController, decoration: _inputDecoration('₹0'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 20),
            const Text('Category', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: ExpenseCategory.values.map((cat) => CategoryPill(
                category: cat,
                isSelected: _selectedCategory == cat,
                onTap: () => setState(() => _selectedCategory = cat),
              )).toList(),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: _submit,
              child: BorderedContainer(
                backgroundColor: AppColors.lime,
                borderWidth: 3, 
                borderRadius: 14,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    // DYNAMIC TEXT:
                    _selectedCategory.isIncome ? 'Save Income 🚀' : 'Save Expense 🚀',
                    style: const TextStyle(
                      fontSize: 16, 
                      fontWeight: FontWeight.w700, 
                      color: AppColors.black
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}