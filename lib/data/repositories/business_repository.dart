import 'package:dio/dio.dart';
import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/services/api_client.dart';

class BusinessRepository {
  final ApiClient _api;

  BusinessRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  Future<List<BusinessModel>> getMyBusinesses() async {
    final response = await _api.get(
      '/businesses',
      options: await _api.authenticatedOptions(),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return (data['businesses'] as List<dynamic>)
        .map(
          (item) =>
              BusinessModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<BusinessModel> createBusiness({
    required String name,
    String? legalName,
    String businessType = 'merchant',
  }) async {
    final response = await _api.post(
      '/businesses',
      data: {
        'name': name.trim(),
        if (legalName != null && legalName.trim().isNotEmpty)
          'legalName': legalName.trim(),
        'businessType': businessType,
        'currency': 'XOF',
      },
      options: await _api.authenticatedOptions(),
    );
    return BusinessModel.fromJson(
      Map<String, dynamic>.from(response.data['data']['business'] as Map),
    );
  }

  Future<List<BusinessMemberModel>> getMembers(String businessId) async {
    final response = await _api.get(
      '/businesses/$businessId/members',
      options: await _api.authenticatedOptions(),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return (data['members'] as List<dynamic>)
        .map(
          (item) => BusinessMemberModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> addMember(String businessId, String email, String role) async {
    await _api.post(
      '/businesses/$businessId/members',
      data: {'email': email.trim(), 'role': role},
      options: await _api.authenticatedOptions(),
    );
  }

  Future<void> updateMemberRole(
    String businessId,
    String uid,
    String role,
  ) async {
    await _api.patch(
      '/businesses/$businessId/members/$uid',
      data: {'role': role},
      options: await _api.authenticatedOptions(),
    );
  }

  Future<void> removeMember(String businessId, String uid) async {
    await _api.delete(
      '/businesses/$businessId/members/$uid',
      options: await _api.authenticatedOptions(),
    );
  }

  static String readableError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        final message = (data['error'] as Map)['message'];
        if (message is String && message.isNotEmpty) return message;
      }
      return error.message ?? 'La requête entreprise a échoué.';
    }
    return error.toString();
  }
}
