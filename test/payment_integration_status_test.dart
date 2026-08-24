import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/mobile_money_provider.dart';
import 'package:fin_trace/data/services/cinetpay_service.dart';
import 'package:fin_trace/data/services/mobile_money_api_service.dart';
import 'package:fin_trace/data/services/payment_integration_status.dart';

void main() {
  group('Payment integrations', () {
    test('external providers are explicitly pending integration', () {
      expect(
        MobileMoneyApiService.integrationStatus,
        PaymentIntegrationStatus.pendingIntegration,
      );
      expect(
        CinetPayService.integrationStatus,
        PaymentIntegrationStatus.pendingIntegration,
      );
    });

    test('mobile money does not initiate a simulated payment', () async {
      await expectLater(
        MobileMoneyApiService().initiatePayment(
          provider: MobileMoneyProvider.orangeMoney,
          phoneNumber: '+2250700000000',
          amount: 3000,
          currency: 'XOF',
          description: 'Test',
        ),
        throwsA(isA<PaymentIntegrationUnavailableException>()),
      );
    });

    test('CinetPay does not create a local payment transaction', () async {
      await expectLater(
        CinetPayService().initiatePayment(
          userId: 'user-1',
          amount: 3000,
          currency: 'XOF',
          description: 'Test',
          operatorCode: 'orange',
        ),
        throwsA(isA<PaymentIntegrationUnavailableException>()),
      );
    });
  });
}
