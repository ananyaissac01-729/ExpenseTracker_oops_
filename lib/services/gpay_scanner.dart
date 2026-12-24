import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:oops/services/payment_parser.dart';
import 'package:flutter/foundation.dart'; // Added for debugPrint

class GPayScanResult {
  final int? amount;
  final String? receiver; // the sender, when money was received
  final PaymentDirection? direction;
  final DateTime date;
  final String rawText;

  GPayScanResult({this.amount, this.receiver, this.direction, required this.date, required this.rawText});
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
    final lines = [
      for (final block in recognizedText.blocks)
        for (final line in block.lines) OcrLine(line.text, line.boundingBox.height),
    ];

    final direction = parseDirection(lines);
    final int? foundAmount = parseAmount(lines);
    final String? foundReceiver = parseName(lines, direction);
    DateTime? foundDate;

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
      direction: direction,
      date: foundDate ?? DateTime.now(),
      rawText: raw,
    );
  }

  void dispose() => _textRecognizer.close();
}