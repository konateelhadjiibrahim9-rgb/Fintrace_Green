import 'package:dio/dio.dart';

/// Extracts the backend's `{ error: { message } }` contract without exposing
/// Dio internals to a screen or a snackbar.
String userFacingErrorMessage(Object error) {
  if (error is DioException) {
    final responseData = error.response?.data;
    if (responseData is Map) {
      final nestedError = responseData['error'];
      if (nestedError is Map && nestedError['message'] is String) {
        return (nestedError['message'] as String).trim();
      }
      if (responseData['message'] is String) {
        return (responseData['message'] as String).trim();
      }
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'La requête a expiré. Vérifiez votre connexion puis réessayez.';
      case DioExceptionType.connectionError:
        return 'Connexion au serveur impossible. Vérifiez votre réseau puis réessayez.';
      default:
        return 'La demande a échoué. Vérifiez les informations puis réessayez.';
    }
  }

  if (error is StateError) return error.message.toString();
  if (error is ArgumentError) {
    return error.message?.toString() ?? 'Données invalides.';
  }
  return 'Une erreur est survenue. Réessayez dans un instant.';
}
