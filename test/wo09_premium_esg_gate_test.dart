import 'package:fin_trace/presentation/screens/esg/premium_esg_load_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('does not start ESG loading before Premium access', () {
    var loadCount = 0;

    runPremiumESGDataLoad(hasPremiumAccess: false, load: () => loadCount++);

    expect(loadCount, 0);
  });

  test('starts ESG loading after Premium access', () {
    var loadCount = 0;

    runPremiumESGDataLoad(hasPremiumAccess: true, load: () => loadCount++);

    expect(loadCount, 1);
  });
}
