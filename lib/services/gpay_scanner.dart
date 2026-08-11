import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart'; // Added for debugPrint

class GPayScanResult {
  final int? amount;
  final String? receiver;
  final DateTime date;
  final String rawText;

  GPayScanResult({this.amount, this.receiver, required this.date, required this.rawText});
}

class GPayScanner {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer();

  Future<File?> pickScreenshot() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    return image != null ? File(image.path) : null;
  }

  Future<File?> takePhoto() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    return image != null ? File(image.path) : null;
  }

  Future<GPayScanResult?> scanImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
    
    String raw = recognizedText.text;
    List<String> lines = raw.split('\n');
    
    int? foundAmount;
    String? foundReceiver;
    DateTime? foundDate;

    // 1. IMPROVED AMOUNT DETECTION
    for (String line in lines) {
      String cleanLine = line.trim();
      
      // Look for any line containing the Indian Rupee symbol
      if (cleanLine.contains('₹') || cleanLine.contains('Rs') || cleanLine.contains('RS')) {
        // Strip everything except digits and dots (e.g. ₹ 32.00 -> 32.00)
        String digitsOnly = cleanLine.replaceAll(RegExp(r'[^0-9.]'), '');
        double? parsed = double.tryParse(digitsOnly);
        if (parsed != null && parsed > 0) {
          foundAmount = parsed.toInt();
          break; // We found the main amount
        }
      }
    }

    // Fallback: If no ₹ found, look for first numeric line that looks like a price (0-50,000)
    if (foundAmount == null) {
      for (String line in lines) {
        String clean = line.replaceAll(' ', '').trim();
        if (RegExp(r'^\d+(\.\d{2})?$').hasMatch(clean)) {
           int? val = double.tryParse(clean)?.toInt();
           if (val != null && val > 0 && val < 50000) {
             foundAmount = val;
             break;
           }
        }
      }
    }

    // 2. RECEIVER DETECTION (Flexible Search)
    for (int i = 0; i < lines.length; i++) {
      String line = lines[i].trim().toLowerCase();
      
      // Check for "to [Name]" or "paid to [Name]"
      if (line.startsWith('to ') || line.contains('paid to')) {
        // If the line has the name (like 'To Moulavi'), take the name
        if (line.length > 5) {
          foundReceiver = lines[i].replaceAll(RegExp(r'to\s+|paid\s+to\s+', caseSensitive: false), '').trim();
        } else if (i + 1 < lines.length) {
          // If name is on next line, take that
          foundReceiver = lines[i + 1].trim();
        }
        break;
      }
    }

    // 3. DATE DETECTION (Matches "12 June 2026")
    RegExp dateRegExp = RegExp(r'(\d{1,2})\s(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s(\d{4})');
    var dateMatch = dateRegExp.firstMatch(raw);
    if (dateMatch != null) {
      try {
        String day = dateMatch.group(1)!;
        String month = dateMatch.group(2)!;
        String year = dateMatch.group(3)!;
        foundDate = DateFormat("d MMM yyyy").parse("$day $month $year");
      } catch (e) {
        debugPrint("Date error: $e");
      }
    }

    return GPayScanResult(
      amount: foundAmount,
      receiver: foundReceiver,
      date: foundDate ?? DateTime.now(),
      rawText: raw,
    );
  }

  void dispose() => _textRecognizer.close();
}