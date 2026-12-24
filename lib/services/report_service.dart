import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:oops/models/expense.dart';

class ReportService {
  Future<void> generateAndShareReport(List<Expense> expenses, String title) async {
    final pdf = pw.Document();

    // Calculate Totals
    int totalIncome = 0;
    int totalExpense = 0;
    for (var e in expenses) {
      if (e.category.isIncome) totalIncome += e.amount;
      else totalExpense += e.amount;
    }
    int netSavings = totalIncome - totalExpense;

    // Build PDF UI
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        build: (pw.Context context) {
          return [
              pw.Text('Kakeibo Account Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.Text(title, style: const pw.TextStyle(fontSize: 16, color: PdfColors.grey)),
              pw.SizedBox(height: 20),
              
              // Summary Box
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(border: pw.Border.all(width: 2)),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _pdfStat('Income', 'Rs $totalIncome'),
                    _pdfStat('Expenses', 'Rs $totalExpense'),
                    _pdfStat('Net', 'Rs $netSavings'),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),

              // Table Header
              pw.Row(
                children: [
                  pw.Expanded(child: pw.Text('Date', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(child: pw.Text('Item', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(child: pw.Text('Category', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Text('Amount', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Divider(),

              // Transaction List
              ...expenses.map((e) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Row(
                  children: [
                    pw.Expanded(child: pw.Text(DateFormat('dd MMM').format(e.date))),
                    pw.Expanded(child: pw.Text(e.title)),
                    pw.Expanded(child: pw.Text(e.category.label)),
                    pw.Text(e.category.isIncome ? '+Rs ${e.amount}' : '-Rs ${e.amount}'),
                  ],
                ),
              )),
          ];
        },
      ),
    );

    // Save and Share
    final output = await getTemporaryDirectory();
    final today = DateFormat('dd-MM-yyyy').format(DateTime.now());
    final file = File("${output.path}/Kakeibo_Report_$today.pdf");
    await file.writeAsBytes(await pdf.save());
    
    // Open the "Share" menu (WhatsApp/Email/etc)
    await Share.shareXFiles([XFile(file.path)], text: 'Here is my $title from Kakeibo! 💸');
  }

  pw.Widget _pdfStat(String label, String val) {
    return pw.Column(children: [
      pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
      pw.Text(val, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
    ]);
  }
}