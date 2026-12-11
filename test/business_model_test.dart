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
  });
}
