import 'package:flutter_test/flutter_test.dart';
import 'package:oops/services/payment_parser.dart';

List<OcrLine> ocr(Map<String, double> m) => [for (final e in m.entries) OcrLine(e.key, e.value)];

void main() {
  test('reads Rs. with a dot and commas', () {
    expect(parseAmount(ocr({'Rs. 250': 40})), 250);
    expect(parseAmount(ocr({'₹1,00,000.00': 40})), 100000);
  });

  test('picks the largest text, not the first number', () {
    expect(parseAmount(ocr({'45': 12, 'Rs 5 cashback': 14, '1,250': 60, '9876543210': 20, '2026': 16})), 1250);
  });

  test('tells sent from received', () {
    final sent = ocr({'To Anu': 30, '₹50': 60, 'From: Suzza': 20});
    final got = ocr({'From Anu': 30, '₹50': 60, 'To: Suzza': 20});
    expect(parseDirection(sent), PaymentDirection.sent);
    expect(parseDirection(got), PaymentDirection.received);
    expect(parseName(got, PaymentDirection.received), 'Anu');
    expect(parseDirection(ocr({'₹50': 60})), isNull);
  });
}
