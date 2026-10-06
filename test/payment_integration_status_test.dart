import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/payment_method_model.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';

void main() {
  test('distinguishes prepared and temporarily unavailable methods', () {
    expect(
      PaymentIntegrations.forMethod(PaymentMethodType.mobileMoney).availability,
      PaymentMethodAvailability.prepared,
    );
    expect(
      PaymentIntegrations.forMethod(PaymentMethodType.bankCard).availability,
      PaymentMethodAvailability.temporarilyUnavailable,
    );
    expect(
      PaymentIntegrations.forMethod(PaymentMethodType.bankTransfer).canInitiate,
      isFalse,
    );
  });
}
