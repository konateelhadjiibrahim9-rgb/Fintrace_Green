import 'package:dio/dio.dart';
import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/models/business_journal_outbox_item.dart';
import 'package:fin_trace/data/models/business_obligation_model.dart';
import 'package:fin_trace/data/services/api_client.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BusinessJournalFilter {
  final DateTime startDate;
  final DateTime endDate;
  final String? cashboxId;
  final String? category;
  final String? entryType;
  final int page;

  const BusinessJournalFilter({
    required this.startDate,
    required this.endDate,
    this.cashboxId,
    this.category,
    this.entryType,
    this.page = 1,
  });

  Map<String, dynamic> toQueryParameters() => {
    'startDate': startDate.toUtc().toIso8601String(),
    'endDate': endDate.toUtc().toIso8601String(),
    if (cashboxId != null) 'cashboxId': cashboxId,
    if (category != null && category!.isNotEmpty) 'category': category,
    if (entryType != null) 'entryType': entryType,
    'page': page,
    'limit': 50,
  };

  @override
  bool operator ==(Object other) =>
      other is BusinessJournalFilter &&
      other.startDate == startDate &&
      other.endDate == endDate &&
      other.cashboxId == cashboxId &&
      other.category == category &&
      other.entryType == entryType &&
      other.page == page;

  @override
  int get hashCode =>
      Object.hash(startDate, endDate, cashboxId, category, entryType, page);
}

class BusinessLedgerRepository {
  final ApiClient _api;
  final Uuid _uuid;

  BusinessLedgerRepository({ApiClient? apiClient, Uuid? uuid})
    : _api = apiClient ?? ApiClient(),
      _uuid = uuid ?? const Uuid();

  String newIdempotencyKey() => _uuid.v4();

  Future<BusinessObligationPage> getObligations(
    String businessId,
    BusinessObligationKind kind, {
    int page = 1,
    int limit = 50,
  }) async {
    if (page < 1 || limit < 1 || limit > 100) {
      throw ArgumentError('Page ou limite d’obligations invalide.');
    }
    final response = await _api.get(
      '/businesses/$businessId/obligations/${kind.apiValue}',
      queryParameters: {'page': page, 'limit': limit},
      options: await _api.authenticatedOptions(),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    final result = BusinessObligationPage.fromJson(data, kind);
    if (result.page != page || result.limit != limit) {
      throw const FormatException('Pagination d’obligations incohérente.');
    }
    return result;
  }

  Future<BusinessJournalEntryModel> sendOutboxItem(
    BusinessJournalOutboxItem item, {
    required String expectedUid,
  }) async {
    // Race guard only; backend authorization remains authoritative.
    if (item.ownerUid != expectedUid ||
        FirebaseAuth.instance.currentUser?.uid != expectedUid) {
      throw StateError(
        'La session a changé avant la synchronisation du journal.',
      );
    }
    final options = await _api.authenticatedOptions();
    if (FirebaseAuth.instance.currentUser?.uid != expectedUid) {
      throw StateError(
        'La session a changé avant la synchronisation du journal.',
      );
    }
    return createJournalEntry(
      item.businessId,
      entryType: item.entryType,
      cashboxId: item.cashboxId,
      targetCashboxId: item.targetCashboxId,
      amount: item.amount,
      category: item.category,
      description: item.description,
      date: item.date,
      idempotencyKey: item.idempotencyKey,
      authenticatedOptions: options,
    );
  }

  Future<List<BusinessCashboxModel>> getCashboxes(String businessId) async {
    final response = await _api.get(
      '/businesses/$businessId/cashboxes',
      options: await _api.authenticatedOptions(),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return (data['cashboxes'] as List<dynamic>)
        .map(
          (item) => BusinessCashboxModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<BusinessCashboxModel> createCashbox(
    String businessId, {
    required String name,
    required BusinessCashboxType type,
    String? provider,
    required int openingBalance,
  }) async {
    final response = await _api.post(
      '/businesses/$businessId/cashboxes',
      data: {
        'name': name.trim(),
        'type': _cashboxTypeValue(type),
        if (provider != null) 'provider': provider,
        'openingBalance': openingBalance,
      },
      options: await _api.authenticatedOptions(),
    );
    return BusinessCashboxModel.fromJson(
      Map<String, dynamic>.from(response.data['data']['cashbox'] as Map),
    );
  }

  Future<BusinessCashboxModel> updateCashbox(
    String businessId,
    String cashboxId, {
    String? name,
    String? status,
  }) async {
    final response = await _api.patch(
      '/businesses/$businessId/cashboxes/$cashboxId',
      data: {
        if (name != null) 'name': name.trim(),
        if (status != null) 'status': status,
      },
      options: await _api.authenticatedOptions(),
    );
    return BusinessCashboxModel.fromJson(
      Map<String, dynamic>.from(response.data['data']['cashbox'] as Map),
    );
  }

  Future<BusinessJournalPage> getJournalEntries(
    String businessId,
    BusinessJournalFilter filter,
  ) async {
    final response = await _api.get(
      '/businesses/$businessId/journal-entries',
      queryParameters: filter.toQueryParameters(),
      options: await _api.authenticatedOptions(),
    );
    return BusinessJournalPage.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  Future<BusinessJournalEntryModel> createJournalEntry(
    String businessId, {
    required String entryType,
    required String cashboxId,
    String? targetCashboxId,
    required int amount,
    String? category,
    String? description,
    required DateTime date,
    String? idempotencyKey,
    Options? authenticatedOptions,
  }) async {
    final authOptions =
        authenticatedOptions ?? await _api.authenticatedOptions();
    final response = await _api.post(
      '/businesses/$businessId/journal-entries',
      data: {
        'entryType': entryType,
        'cashboxId': cashboxId,
        if (targetCashboxId != null) 'targetCashboxId': targetCashboxId,
        'amount': amount,
        if (category != null) 'category': category.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'date': date.toUtc().toIso8601String(),
      },
      options: Options(
        headers: {
          ...?authOptions.headers,
          'Idempotency-Key': idempotencyKey ?? _uuid.v4(),
        },
      ),
    );
    return BusinessJournalEntryModel.fromJson(
      Map<String, dynamic>.from(response.data['data']['entry'] as Map),
    );
  }

  Future<BusinessCashboxSummary> getCashboxSummary(
    String businessId,
    String cashboxId, {
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await _api.get(
      '/businesses/$businessId/cashboxes/$cashboxId/summary',
      queryParameters: {
        'startDate': startDate.toUtc().toIso8601String(),
        'endDate': endDate.toUtc().toIso8601String(),
      },
      options: await _api.authenticatedOptions(),
    );
    return BusinessCashboxSummary.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  static String _cashboxTypeValue(BusinessCashboxType type) => switch (type) {
    BusinessCashboxType.cash => 'cash',
    BusinessCashboxType.bank => 'bank',
    BusinessCashboxType.mobileMoney => 'mobile_money',
  };

  static String readableError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        final message = (data['error'] as Map)['message'];
        if (message is String && message.isNotEmpty) return message;
      }
      return error.message ?? 'Une erreur réseau est survenue.';
    }
    return error.toString();
  }
}
