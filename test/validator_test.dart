import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/core/utils/app_validator.dart';

void main() {
  group('AppValidator Tests', () {
    test('validateEmail - valid email', () {
      final result = AppValidator.validateEmail('test@example.com');
      expect(result, null);
    });

    test('validateEmail - invalid email', () {
      final result = AppValidator.validateEmail('invalid-email');
      expect(result, isNotEmpty);
    });

    test('validateEmail - empty email', () {
      final result = AppValidator.validateEmail('');
      expect(result, isNotEmpty);
    });

    test('validatePassword - valid password', () {
      final result = AppValidator.validatePassword('Password123!');
      expect(result, null);
    });

    test('validatePassword - short password', () {
      final result = AppValidator.validatePassword('Pass1!');
      expect(result, isNotEmpty);
    });

    test('validatePassword - empty password', () {
      final result = AppValidator.validatePassword('');
      expect(result, isNotEmpty);
    });

    test('validateName - valid name', () {
      final result = AppValidator.validateName('John Doe');
      expect(result, null);
    });

    test('validateName - empty name', () {
      final result = AppValidator.validateName('');
      expect(result, isNotEmpty);
    });

    test('validateName - short name', () {
      final result = AppValidator.validateName('J');
      expect(result, isNotEmpty);
    });

    test('validateAmount - valid amount', () {
      final result = AppValidator.validateAmount('50000');
      expect(result, null);
    });

    test('validateAmount - zero amount', () {
      final result = AppValidator.validateAmount('0');
      expect(result, isNotEmpty);
    });

    test('validateAmount - negative amount', () {
      final result = AppValidator.validateAmount('-100');
      expect(result, isNotEmpty);
    });

    test('validateAmount - invalid amount', () {
      final result = AppValidator.validateAmount('invalid');
      expect(result, isNotEmpty);
    });

    test('validateAmount - empty amount', () {
      final result = AppValidator.validateAmount('');
      expect(result, isNotEmpty);
    });

    test('isValidEmail - true cases', () {
      expect(AppValidator.isValidEmail('test@example.com'), true);
      expect(AppValidator.isValidEmail('user+tag@domain.co.uk'), true);
    });

    test('isValidEmail - false cases', () {
      expect(AppValidator.isValidEmail('invalid'), false);
      expect(AppValidator.isValidEmail('test@'), false);
      expect(AppValidator.isValidEmail('@example.com'), false);
    });

    test('isValidPassword - strong password', () {
      expect(AppValidator.isValidPassword('StrongPass123!'), true);
    });

    test('isValidPassword - weak password', () {
      expect(AppValidator.isValidPassword('weak'), false);
      expect(AppValidator.isValidPassword('12345678'), false);
    });

    test('isValidAmount - valid amounts', () {
      expect(AppValidator.isValidAmount('100'), true);
      expect(AppValidator.isValidAmount('10000.50'), true);
    });

    test('isValidAmount - invalid amounts', () {
      expect(AppValidator.isValidAmount('0'), false);
      expect(AppValidator.isValidAmount('-100'), false);
      expect(AppValidator.isValidAmount('abc'), false);
    });
  });
}
