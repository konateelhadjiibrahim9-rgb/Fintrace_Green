import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/business_model.dart';

void main() {
  group('BusinessModel', () {
    test('reads membership role and XOF business fields from API payload', () {
      final business = BusinessModel.fromJson({
        'id': 'shop-1',
        'name': 'Boutique A',
        'ownerUid': 'owner-1',
        'businessType': 'merchant',
        'currency': 'XOF',
        'status': 'active',
        'role': 'owner',
      });

      expect(business.id, 'shop-1');
      expect(business.name, 'Boutique A');
      expect(business.currency, 'XOF');
      expect(business.role, 'owner');
    });

    test('reads the member identity and access role', () {
      final member = BusinessMemberModel.fromJson({
        'uid': 'staff-1',
        'email': 'staff@example.ci',
        'displayName': 'Équipe',
        'role': 'manager',
        'status': 'active',
      });

      expect(member.email, 'staff@example.ci');
      expect(member.role, 'manager');
      expect(member.status, 'active');
    });

    test(
      'parses Mobile Money cashboxes and keeps XOF balances as integers',
      () {
        final cashbox = BusinessCashboxModel.fromJson({
          'id': 'wave-1',
          'businessId': 'shop-1',
          'name': 'Wave',
          'type': 'mobile_money',
          'provider': 'wave',
          'openingBalance': 10000,
          'currentBalance': 12500,
          'totalIncome': 3000,
          'totalExpense': 500,
          'transfersIn': 0,
          'transfersOut': 0,
          'status': 'active',
        });

        expect(cashbox.type, BusinessCashboxType.mobileMoney);
        expect(cashbox.currentBalance, 12500);
        expect(cashbox.provider, 'wave');
      },
    );

    test(
      'parses transfer entries separately from gross income and expenses',
      () {
        final page = BusinessJournalPage.fromJson({
          'entries': [
            {
              'id': 'transfer-1',
              'businessId': 'shop-1',
              'entryType': 'transfer',
              'cashboxId': 'cash-1',
              'targetCashboxId': 'wave-1',
              'amount': 500,
              'category': 'internal_transfer',
              'description': '',
              'date': '2026-12-11T10:00:00.000Z',
              'createdBy': 'owner-1',
            },
          ],
          'totals': {
            'grossIncome': 0,
            'grossExpense': 0,
            'transfersIn': 0,
            'transfersOut': 0,
            'transferCount': 1,
            'entryCount': 1,
          },
          'pagination': {'page': 1, 'totalPages': 1},
        });

        expect(page.entries.single.entryType, 'transfer');
        expect(page.entries.single.targetCashboxId, 'wave-1');
        expect(page.totals.grossIncome, 0);
        expect(page.totals.grossExpense, 0);
        expect(page.totals.transferCount, 1);
      },
    );
  });
}
