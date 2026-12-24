import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:oops/models/expense.dart';

class StorageService {
  Future<File> get _localFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/expenses.json');
  }

  /// Keeps the old file as a backup, so it isn't uploaded again.
  Future<void> markUploaded() async {
    final file = await _localFile;
    if (await file.exists()) await file.rename('${file.path}.uploaded');
  }

  Future<void> saveExpenses(List<Expense> expenses) async {
    final file = await _localFile;
    final jsonList = expenses.map((exp) => {
      'id': exp.id,
      'title': exp.title,
      'amount': exp.amount, // Saves as int
      'category': exp.category.name,
      'date': exp.date.toIso8601String(),
    }).toList();
    await file.writeAsString(jsonEncode(jsonList));
  }

  Future<List<Expense>> loadExpenses() async {
    try {
      final file = await _localFile;
      if (!await file.exists()) return [];
      final List<dynamic> jsonList = jsonDecode(await file.readAsString());
      return jsonList.map((json) => Expense(
        id: json['id'],
        title: json['title'],
        amount: (json['amount'] as num).toInt(), // Loads as int
        category: ExpenseCategory.values.firstWhere((cat) => cat.name == json['category'], orElse: () => ExpenseCategory.other),
        date: DateTime.parse(json['date']),
      )).toList();
    } catch (e) { return []; }
  }
}