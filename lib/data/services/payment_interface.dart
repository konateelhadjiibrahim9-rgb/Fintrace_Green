import 'package:firebase_auth/firebase_auth.dart';

/// Interface pour les services de paiement
/// Pattern Adaptateur pour permettre une transition future vers les APIs officielles
abstract class IPaymentService {
  /// Initialise un paiement manuel
  /// 
  /// [userId] - ID de l'utilisateur effectuant le paiement
  /// [amount] - Montant du paiement
  /// [currency] - Devise (par défaut 'XOF')
  /// [paymentMethod] - Méthode de paiement ('orange_money', 'mtn_money', 'moov_money')
  /// [phoneNumber] - Numéro de téléphone pour le Mobile Money
  /// 
  /// Retourne l'ID du paiement créé ou null en cas d'erreur
  Future<String?> initiatePayment({
    required String userId,
    required double amount,
    String currency = 'XOF',
    required String paymentMethod,
    required String phoneNumber,
  });

  /// Valide un paiement en attente
  /// 
  /// [paymentId] - ID du paiement à valider
  /// [adminId] - ID de l'admin effectuant la validation
  /// 
  /// Retourne true si la validation a réussi
  Future<bool> validatePayment({
    required String paymentId,
    required String adminId,
  });

  /// Rejette un paiement en attente
  /// 
  /// [paymentId] - ID du paiement à rejeter
  /// [adminId] - ID de l'admin effectuant le rejet
  /// [reason] - Raison du rejet (optionnel)
  /// 
  /// Retourne true si le rejet a réussi
  Future<bool> rejectPayment({
    required String paymentId,
    required String adminId,
    String? reason,
  });

  /// Récupère les paiements en attente pour un admin
  /// 
  /// Retourne une liste de paiements en attente
  Future<List<Map<String, dynamic>>> getPendingPayments();

  /// Récupère les paiements en attente pour un utilisateur spécifique
  /// 
  /// [userId] - ID de l'utilisateur
  /// 
  /// Retourne une liste de paiements en attente pour l'utilisateur
  Future<List<Map<String, dynamic>>> getUserPendingPayments(String userId);

  /// Vérifie si l'utilisateur actuel est un admin
  /// 
  /// Retourne true si l'utilisateur est un admin
  Future<bool> isAdmin();
}
