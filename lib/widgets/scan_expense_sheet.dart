import 'dart:io';
import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';
import 'package:oops/models/expense.dart';
import 'package:oops/services/gpay_scanner.dart';
import 'package:oops/widgets/bordered_container.dart';
import 'package:oops/widgets/direction_picker.dart';
import 'package:oops/services/payment_parser.dart';

class ScanExpenseSheet extends StatefulWidget {
  final Function(Expense) onAdd;

  const ScanExpenseSheet({super.key, required this.onAdd});

  @override
  State<ScanExpenseSheet> createState() => _ScanExpenseSheetState();
}

class _ScanExpenseSheetState extends State<ScanExpenseSheet> {
  final GPayScanner _scanner = GPayScanner();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  ExpenseCategory _selectedCategory = ExpenseCategory.food;

  bool _isScanning = false;
  bool _isScanned = false;
  File? _selectedImage;
  String _rawText = '';

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan() async {
    final file = await _scanner.pickScreenshot();
    if (file == null) return;

    setState(() {
      _isScanning = true;
      _selectedImage = file;
    });

    final result = await _scanner.scanImage(file);

    setState(() {
      _isScanning = false;
      if (result != null) {
        _isScanned = true;
        _rawText = result.rawText;
        if (result.amount != null) {
          _amountController.text = result.amount!.toInt().toString();
        }
        if (result.receiver != null) {
          _titleController.text = result.receiver!;
        }
        if (result.direction == PaymentDirection.received) {
          _selectedCategory = ExpenseCategory.received;
        }
      }
    });
  }

  Future<void> _captureAndScan() async {
    final file = await _scanner.takePhoto();
    if (file == null) return;

    setState(() {
      _isScanning = true;
      _selectedImage = file;
    });

    final result = await _scanner.scanImage(file);

    setState(() {
      _isScanning = false;
      if (result != null) {
        _isScanned = true;
        _rawText = result.rawText;
        if (result.amount != null) {
          _amountController.text = result.amount!.toInt().toString();
        }
        if (result.receiver != null) {
          _titleController.text = result.receiver!;
        }
        if (result.direction == PaymentDirection.received) {
          _selectedCategory = ExpenseCategory.received;
        }
      }
    });
  }

  void _submit() {
    if (_amountController.text.isEmpty) return;

    final expense = Expense(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.isNotEmpty
          ? _titleController.text
          : 'GPay Payment',
      amount: double.tryParse(_amountController.text.replaceAll(',', ''))?.round() ?? 0,
      category: _selectedCategory,
      date: DateTime.now(),
    );

    widget.onAdd(expense);
    Navigator.pop(context);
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
            Center(
              child: Container(
                width: 40, height: 5,
                decoration: BoxDecoration(
                  color: AppColors.grayText.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Scan Payment 📸', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.black)),
                _CloseButton(onTap: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 20),
            if (!_isScanned) ...[
              Row(
                children: [
                  _ScanOption(onTap: _isScanning ? null : _pickAndScan, icon: '🖼️', label: 'Gallery', color: AppColors.pastelBlue),
                  const SizedBox(width: 12),
                  _ScanOption(onTap: _isScanning ? null : _captureAndScan, icon: '📷', label: 'Camera', color: AppColors.pastelPurple),
                ],
              ),
              if (_isScanning) _ScanningIndicator(),
            ],
            if (_isScanned) ...[
              if (_selectedImage != null) _ImagePreview(file: _selectedImage!),
              const SizedBox(height: 16),
              _DetailField(
                controller: _titleController,
                label: _selectedCategory.isIncome ? 'Received from' : 'Paid to',
                hint: 'e.g. Swiggy, Amazon',
              ),
              const SizedBox(height: 16),
              _DetailField(controller: _amountController, label: 'Amount', hint: '0', isAmount: true),
              const SizedBox(height: 16),
              DirectionPicker(
                selected: _selectedCategory,
                onChanged: (cat) => setState(() => _selectedCategory = cat),
              ),
              const SizedBox(height: 24),
              _SubmitButton(onTap: _submit),
            ],
          ],
        ),
      ),
    );
  }
}

// Sub-widgets for cleaner code
class _CloseButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CloseButton({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
          color: AppColors.pastelPink,
          border: Border.all(color: AppColors.black, width: 2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Center(child: Text('✕', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
      ),
    );
  }
}

class _ScanOption extends StatelessWidget {
  final VoidCallback? onTap;
  final String icon;
  final String label;
  final Color color;
  const _ScanOption({this.onTap, required this.icon, required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: BorderedContainer(
          backgroundColor: color,
          borderWidth: 2,
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 30)),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.black)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanningIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        children: [
          SizedBox(height: 20),
          CircularProgressIndicator(color: AppColors.black, strokeWidth: 3),
          SizedBox(height: 12),
          Text('Scanning payment details...', style: TextStyle(color: AppColors.grayText, fontWeight: FontWeight.w500)),
          SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  final File file;
  const _ImagePreview({required this.file});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120, width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.black, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(file, fit: BoxFit.cover),
      ),
    );
  }
}

class _DetailField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final bool isAmount;
  const _DetailField({required this.controller, required this.label, required this.hint, this.isAmount = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isAmount ? const TextInputType.numberWithOptions(decimal: true) : null,
          decoration: InputDecoration(
            prefixText: isAmount ? '₹ ' : null,
            hintText: hint,
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.black, width: 2)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.black, width: 2)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.black, width: 3)),
          ),
          style: TextStyle(fontWeight: isAmount ? FontWeight.bold : FontWeight.normal, fontSize: isAmount ? 20 : 16),
        ),
      ],
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SubmitButton({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: BorderedContainer(
        backgroundColor: AppColors.lime,
        borderWidth: 3, borderRadius: 14,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: const Center(
          child: Text('Save 🚀', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.black)),
        ),
      ),
    );
  }
}