import 'package:fin_trace/data/services/pdf_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('converts Firestore integer scores without throwing', () {
    expect(pdfScoreOrDefault(72, 0), 72.0);
  });

  test('uses the fallback when the score is absent or not numeric', () {
    expect(pdfScoreOrDefault(null, 50), 50);
    expect(pdfScoreOrDefault('72', 50), 50);
  });
}
