// Pure Dart parsing of OCR text, kept separate from ML Kit so it can be tested.

enum PaymentDirection { sent, received }

class OcrLine {
  final String text;
  final double height; // height of the text on screen
  const OcrLine(this.text, this.height);
}

const _number = r'(\d{1,3}(?:,\d{2,3})+|\d+)(\.\d{1,2})?';

// A number right after a currency marker, anywhere in the line.
final _marked = RegExp(r'(?:₹|\bRs\.?|\bINR)\s*' + _number, caseSensitive: false);
// A line that is only a number. OCR often turns ₹ into a stray symbol.
final _bare = RegExp(r'^\s*[%=?<>F₹]?\s*' + _number + r'\s*$');

/// Returns the amount written in the largest text, or null if none is found.
int? parseAmount(List<OcrLine> lines) {
  double? best;
  double bestHeight = -1;

  for (final line in lines) {
    final marked = _marked.firstMatch(line.text);
    final match = marked ?? _bare.firstMatch(line.text);
    if (match == null) continue;

    final whole = match.group(1)!;
    final value = double.parse(whole.replaceAll(',', '') + (match.group(2) ?? ''));
    if (value <= 0) continue;

    if (marked == null) {
      // Skip years, and long IDs such as phone or UPI reference numbers.
      if (RegExp(r'^20\d\d$').hasMatch(whole)) continue;
      if (!whole.contains(',') && whole.length > 6) continue;
    }

    if (line.height > bestHeight) {
      best = value;
      bestHeight = line.height;
    }
  }
  return best?.round();
}

/// Returns null when the screenshot doesn't say, so the user can choose.
PaymentDirection? parseDirection(List<OcrLine> lines) {
  final texts = lines.map((l) => l.text.trim().toLowerCase()).toList();

  // Explicit wording wins.
  for (final t in texts) {
    if (RegExp(r'\b(received from|you received|money received)\b').hasMatch(t)) {
      return PaymentDirection.received;
    }
    if (RegExp(r'\b(paid to|you paid|sent to|money sent|debited from)\b').hasMatch(t)) {
      return PaymentDirection.sent;
    }
  }

  // GPay shows both "To" and "From"; the first one is the headline.
  for (final t in texts) {
    if (RegExp(r'^from\b').hasMatch(t)) return PaymentDirection.received;
    if (RegExp(r'^to\b').hasMatch(t)) return PaymentDirection.sent;
  }
  return null;
}

/// The other person: who you paid, or who paid you.
String? parseName(List<OcrLine> lines, PaymentDirection? direction) {
  final prefix = direction == PaymentDirection.received
      ? RegExp(r'^\s*(received from|from)\b\s*:?\s*', caseSensitive: false)
      : RegExp(r'^\s*(paid to|sent to|to)\b\s*:?\s*', caseSensitive: false);

  for (int i = 0; i < lines.length; i++) {
    final match = prefix.firstMatch(lines[i].text);
    if (match == null) continue;
    var name = lines[i].text.substring(match.end).trim();
    if (name.isEmpty && i + 1 < lines.length) name = lines[i + 1].text.trim();
    return name.isEmpty ? null : name;
  }
  return null;
}
