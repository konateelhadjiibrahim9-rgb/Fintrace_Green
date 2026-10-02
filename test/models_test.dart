import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/models/transaction_model.dart';
import 'package:fin_trace/data/models/notification_model.dart';
import 'package:fin_trace/data/models/export_model.dart';
import 'package:fin_trace/data/models/settings_model.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:intl/intl.dart' as intl;
import 'package:intl/date_symbol_data_local.dart';

void main() {
  // Initialiser les locales pour les tests
  setUpAll(() async {
    intl.Intl.defaultLocale = 'fr_FR';
    await initializeDateFormatting('fr_FR', null);
  });
  group('AccountModel Tests', () {
    test('AccountModel preserves Mobile Money provider contract fields', () {
      final account = AccountModel(
        id: 'mobile-money-1',
        userId: 'user123',
        name: 'Compte Wave',
        type: 'MOBILE_MONEY',
        initialBalance: 0,
        currentBalance: 0,
        currency: 'XOF',
        provider: 'wave',
        phoneNumber: '+2250700000000',
        isDefault: true,
        color: '#1F77F2',
        icon: '📱',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final restored = AccountModel.fromJson(account.toJson());

      expect(restored.provider, 'wave');
      expect(restored.phoneNumber, '+2250700000000');
    });
  });

  group('TransactionModel Tests', () {
    test('TransactionModel creation', () {
      final transaction = TransactionModel(
        id: '1',
        userId: 'user123',
        accountId: 'acc1',
        title: 'Restaurant',
        description: 'Test Transaction',
        amount: 50000,
        category: 'Food',
        type: TransactionType.expense,
        date: Timestamp.fromDate(DateTime(2024, 1, 15)),
        createdAt: Timestamp.fromDate(DateTime.now()),
      );

      expect(transaction.id, '1');
      expect(transaction.description, 'Test Transaction');
      expect(transaction.amount, 50000);
      expect(transaction.category, 'Food');
    });

    test('TransactionModel JSON serialization', () {
      final transaction = TransactionModel(
        id: '1',
        userId: 'user123',
        accountId: 'acc1',
        title: 'Taxi',
        description: 'Test',
        amount: 25000,
        category: 'Transport',
        type: TransactionType.expense,
        date: Timestamp.fromDate(DateTime(2024, 1, 15)),
        createdAt: Timestamp.fromDate(DateTime.now()),
      );

      final json = transaction.toJson();
      expect(json['description'], 'Test');
      expect(json['amount'], 25000);
      expect(json['accountType'], 'bank');
    });

    test(
      'preserves explicit Mobile Money account type across JSON and sync',
      () {
        final transaction = TransactionModel(
          id: 'mobile-money-transaction-1',
          userId: 'user123',
          accountId: 'mobile-money-account-1',
          accountType: TransactionAccountType.mobileMoney,
          title: 'Dépôt Wave',
          description: 'Dépôt de test',
          amount: 10000,
          category: 'Revenu',
          type: TransactionType.income,
          date: Timestamp.fromDate(DateTime.utc(2026, 1, 15)),
          createdAt: Timestamp.fromDate(DateTime.utc(2026, 1, 15, 12)),
        );

        final restored = TransactionModel.fromJson(transaction.toJson());
        final restoredFromSync = TransactionModel.fromSyncJson(
          transaction.toSyncJson(),
        );

        expect(transaction.toJson()['accountType'], 'mobileMoney');
        expect(restored.accountType, TransactionAccountType.mobileMoney);
        expect(
          restoredFromSync.accountType,
          TransactionAccountType.mobileMoney,
        );
        expect(restored.accountId, 'mobile-money-account-1');
      },
    );

    test('accepts the canonical uppercase Mobile Money contract', () {
      final transaction = TransactionModel.fromJson({
        'id': 'mobile-money-transaction-2',
        'userId': 'user123',
        'accountId': 'mobile-money-account-2',
        'accountType': 'MOBILE_MONEY',
        'title': 'Paiement',
        'description': 'Paiement de test',
        'amount': 500,
        'category': 'Services',
        'type': 'expense',
        'date': DateTime.utc(2026, 1, 15).toIso8601String(),
        'createdAt': DateTime.utc(2026, 1, 15, 12).toIso8601String(),
      });

      expect(transaction.accountType, TransactionAccountType.mobileMoney);
    });

    test('TransactionModel fromJson', () {
      final json = {
        'id': '1',
        'userId': 'user123',
        'accountId': 'acc1',
        'title': 'Courses',
        'description': 'Test',
        'amount': 15000,
        'category': 'Groceries',
        'type': 'expense',
        'date': DateTime(2024, 1, 15).toIso8601String(),
        'createdAt': DateTime.now().toIso8601String(),
      };

      final transaction = TransactionModel.fromJson(json);
      expect(transaction.description, 'Test');
      expect(transaction.amount, 15000);
    });

    test('TransactionModel copyWith', () {
      final original = TransactionModel(
        id: '1',
        userId: 'user123',
        accountId: 'acc1',
        title: 'Original',
        description: 'Original',
        amount: 50000,
        category: 'Food',
        type: TransactionType.expense,
        date: Timestamp.fromDate(DateTime(2024, 1, 15)),
        createdAt: Timestamp.fromDate(DateTime.now()),
      );

      final updated = original.copyWith(description: 'Updated');
      expect(original.description, 'Original');
      expect(updated.description, 'Updated');
      expect(updated.id, original.id);
    });
  });

  group('NotificationModel Tests', () {
    test('NotificationModel creation', () {
      final notification = NotificationModel(
        id: '1',
        userId: 'user123',
        type: NotificationType.transactionAlert,
        severity: AlertSeverity.info,
        title: 'Test Alert',
        message: 'Test message',
        channels: [NotificationChannel.inApp],
        createdAt: DateTime.now(),
      );

      expect(notification.id, '1');
      expect(notification.type, NotificationType.transactionAlert);
      expect(notification.severity, AlertSeverity.info);
    });

    test('NotificationModel not expired', () {
      final notification = NotificationModel(
        id: '1',
        userId: 'user123',
        type: NotificationType.transactionAlert,
        severity: AlertSeverity.warning,
        title: 'Alert',
        message: 'Message',
        channels: [NotificationChannel.push],
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 7)),
      );

      expect(notification.isExpired, false);
    });

    test('NotificationModel expired', () {
      final notification = NotificationModel(
        id: '1',
        userId: 'user123',
        type: NotificationType.budgetWarning,
        severity: AlertSeverity.critical,
        title: 'Alert',
        message: 'Message',
        channels: [NotificationChannel.email],
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );

      expect(notification.isExpired, true);
    });

    test('NotificationModel labels', () {
      final notification = NotificationModel(
        id: '1',
        userId: 'user123',
        type: NotificationType.budgetWarning,
        severity: AlertSeverity.warning,
        title: 'Budget Alert',
        message: 'You are near limit',
        channels: [NotificationChannel.push],
        createdAt: DateTime.now(),
      );

      expect(notification.getTypeLabel(), 'Avertissement Budget');
      expect(notification.getSeverityLabel(), 'Avertissement');
    });
  });

  group('ExportModel Tests', () {
    test('ExportModel creation', () {
      final export = ExportModel(
        id: '1',
        userId: 'user123',
        format: ExportFormat.pdf,
        period: ExportPeriod.month,
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2024, 1, 31),
        transactionCount: 25,
        totalAmount: 500000,
        createdAt: DateTime.now(),
      );

      expect(export.id, '1');
      expect(export.format, ExportFormat.pdf);
      expect(export.transactionCount, 25);
    });

    test('ExportModel labels', () {
      final export = ExportModel(
        id: '1',
        userId: 'user123',
        format: ExportFormat.csv,
        period: ExportPeriod.quarter,
        startDate: DateTime(2024, 1, 1),
        endDate: DateTime(2024, 3, 31),
        transactionCount: 75,
        totalAmount: 1500000,
        createdAt: DateTime.now(),
      );

      expect(export.getFormatLabel(), 'CSV');
      expect(export.getPeriodLabel(), 'Ce Trimestre');
    });

    test('ExportModel date range', () {
      final start = DateTime(2024, 1, 15);
      final end = DateTime(2024, 2, 15);
      final export = ExportModel(
        id: '1',
        userId: 'user123',
        format: ExportFormat.json,
        period: ExportPeriod.custom,
        startDate: start,
        endDate: end,
        transactionCount: 30,
        totalAmount: 600000,
        createdAt: DateTime.now(),
      );

      expect(export.getDateRange(), isNotEmpty);
    });
  });

  group('SettingsModel Tests', () {
    test('SettingsModel creation with defaults', () {
      final settings = SettingsModel(userId: 'user123');

      expect(settings.userId, 'user123');
      expect(settings.themeMode, ThemeMode.system);
      expect(settings.languageCode, 'fr');
      expect(settings.enableBiometric, false);
      expect(settings.enableNotifications, true);
    });

    test('SettingsModel custom settings', () {
      final settings = SettingsModel(
        userId: 'user123',
        themeMode: ThemeMode.dark,
        languageCode: 'en',
        currencyDisplay: CurrencyDisplay.code,
        dateFormat: DateFormat.mmDdyyyy,
        enableBiometric: true,
      );

      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.languageCode, 'en');
      expect(settings.enableBiometric, true);
    });

    test('SettingsModel labels', () {
      final settings = SettingsModel(
        userId: 'user123',
        themeMode: ThemeMode.dark,
        currencyDisplay: CurrencyDisplay.both,
        dateFormat: DateFormat.yyyyMmDd,
      );

      expect(settings.getThemeModeLabel(), 'Sombre');
      expect(settings.getCurrencyDisplayLabel(), 'Les deux');
      expect(settings.getDateFormatLabel(), 'yyyy/mm/dd');
    });

    test('SettingsModel JSON serialization', () {
      final settings = SettingsModel(
        userId: 'user123',
        themeMode: ThemeMode.dark,
        enableBiometric: true,
      );

      final json = settings.toJson();
      expect(json['userId'], 'user123');
      expect(json['themeMode'], 'dark');
      expect(json['enableBiometric'], true);
    });

    test('SettingsModel fromJson', () {
      final json = {
        'userId': 'user123',
        'themeMode': 'light',
        'languageCode': 'en',
        'currencyDisplay': 'code',
        'dateFormat': 'mmDdyyyy',
        'enableBiometric': true,
        'enableNotifications': false,
      };

      final settings = SettingsModel.fromJson(json);
      expect(settings.themeMode, ThemeMode.light);
      expect(settings.languageCode, 'en');
      expect(settings.enableBiometric, true);
      expect(settings.enableNotifications, false);
    });

    test('SettingsModel copyWith', () {
      final original = SettingsModel(userId: 'user123');
      final updated = original.copyWith(themeMode: ThemeMode.dark);

      expect(original.themeMode, ThemeMode.system);
      expect(updated.themeMode, ThemeMode.dark);
    });
  });
}
