import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';

enum ExpenseCategory {
  food('Food', '🍔', AppColors.pastelPink, false),
  transport('Transport', '🚗', AppColors.pastelBlue, false),
  shopping('Shopping', '🛍️', AppColors.pastelPurple, false),
  entertainment('Entertainment', '🎮', AppColors.pastelYellow, false),
  bills('Mess Bills', '🍥', AppColors.pastelOrange, false),
  health('Health', '💊', AppColors.pastelGreen, false),
  books('Books', '🎒', AppColors.pastelPink, false),
  salary('Salary', '💰', AppColors.pastelGreen, true),
  momma('Parents', '💝', AppColors.pastelPink, true),
  received('Received', '📥', AppColors.pastelGreen, true),
  other('Other', '✨', AppColors.pastelMint, false);

  final String label;
  final String emoji;
  final Color color;
  final bool isIncome;
  const ExpenseCategory(this.label, this.emoji, this.color, this.isIncome);
}

class Expense {
  final String id;
  final String title;
  final int amount;
  final ExpenseCategory category;
  final DateTime date;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  // 1. ADDED: toMap() - Converts object to Firestore format
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category.name, // Save enum name as string
      'date': date.toIso8601String(),
    };
  }

  // 2. ADDED: fromMap() - Creates object from Firestore data
  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      amount: map['amount'] ?? 0,
      category: ExpenseCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => ExpenseCategory.other,
      ),
      date: DateTime.parse(map['date']),
    );
  }
}