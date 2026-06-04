import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/payment_config.dart';

/// Service de gestion des paiements en espèces pour les abonnements Premium
/// Gère les points de paiement, références et confirmations
class CashPaymentService {
  static final CashPaymentService _instance = CashPaymentService._internal();
  factory CashPaymentService() => _instance;
  CashPaymentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Référence à la collection
  CollectionReference get _cashPaymentsCollection =>
      _firestore.collection('cash_payments');

  /// Initier un paiement en espèces
  Future<CashPaymentResult> initiateCashPayment({
    required String userId,
    required double amount,
    required String currency,
    required String description,
    required String subscriptionId,
    String? selectedPointId,
  }) async {
    try {
      // Validation du montant
      if (amount < CashPaymentConfig.minAmount ||
          amount > CashPaymentConfig.maxAmount) {
        return CashPaymentResult(
          success: false,
          errorMessage:
              'Montant invalide. Min: ${CashPaymentConfig.minAmount}, Max: ${CashPaymentConfig.maxAmount}',
          paymentId: null,
          reference: null,
        );
      }

      // Sélectionner le point de paiement (le plus proche par défaut ou celui spécifié)
      final paymentPoint = selectedPointId != null
          ? CashPaymentConfig.paymentPoints.firstWhere(
              (point) => point.id == selectedPointId,
            )
          : _getDefaultPaymentPoint();

      // Générer une référence unique
      final reference = _generateCashPaymentReference();
      final paymentId = _cashPaymentsCollection.doc().id;

      // Créer l'enregistrement du paiement
      final cashPayment = CashPayment(
        id: paymentId,
        userId: userId,
        amount: amount,
        currency: currency,
        description: description,
        reference: reference,
        status: CashPaymentState.pending,
        paymentPoint: paymentPoint,
        subscriptionId: subscriptionId,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(
          const Duration(days: 2),
        ), // Expire après 2 jours
      );

      // Sauvegarder dans Firestore
      await _cashPaymentsCollection
          .doc(paymentId)
          .set(cashPayment.toFirestore());

      // Envoyer les instructions par email
      await _sendCashPaymentInstructions(userId, cashPayment);

      return CashPaymentResult(
        success: true,
        paymentId: paymentId,
        reference: reference,
        paymentPoint: paymentPoint,
        message:
            'Veuillez vous rendre au point de paiement avec la référence: $reference',
        instructions: _generateCashPaymentInstructions(cashPayment),
      );
    } catch (e) {
      AppLogger.info('Erreur lors de l\'initiation du paiement en espèces: $e');
      return CashPaymentResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        paymentId: null,
        reference: null,
      );
    }
  }

  /// Confirmer la réception d'un paiement en espèces
  Future<CashPaymentResult> confirmCashPayment({
    required String paymentId,
    required String adminUserId,
    required String confirmationNote,
    double? actualAmount,
    String? receiptNumber,
    String? proofDocumentUrl,
  }) async {
    try {
      final paymentDoc = await _cashPaymentsCollection.doc(paymentId).get();
      if (!paymentDoc.exists) {
        return CashPaymentResult(
          success: false,
          errorMessage: 'Paiement non trouvé',
          paymentId: paymentId,
          reference: null,
        );
      }

      final payment = CashPayment.fromFirestore(paymentDoc);

      // Mettre à jour le statut
      await _cashPaymentsCollection.doc(paymentId).update({
        'status': CashPaymentState.completed.name,
        'confirmedAt': Timestamp.fromDate(DateTime.now()),
        'confirmedBy': adminUserId,
        'confirmationNote': confirmationNote,
        'actualAmount': actualAmount ?? payment.amount,
        'receiptNumber': receiptNumber,
        'proofDocumentUrl': proofDocumentUrl,
      });

      // Notifier l'utilisateur
      await _notifyCashPaymentConfirmation(payment.userId, payment);

      return CashPaymentResult(
        success: true,
        paymentId: paymentId,
        reference: payment.reference,
        message: 'Paiement confirmé avec succès',
      );
    } catch (e) {
      AppLogger.info('Erreur lors de la confirmation du paiement: $e');
      return CashPaymentResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        paymentId: paymentId,
        reference: null,
      );
    }
  }

  /// Annuler un paiement expiré
  Future<CashPaymentResult> cancelCashPayment({
    required String paymentId,
    required String reason,
  }) async {
    try {
      final paymentDoc = await _cashPaymentsCollection.doc(paymentId).get();
      if (!paymentDoc.exists) {
        return CashPaymentResult(
          success: false,
          errorMessage: 'Paiement non trouvé',
          paymentId: paymentId,
          reference: null,
        );
      }

      await _cashPaymentsCollection.doc(paymentId).update({
        'status': CashPaymentState.cancelled.name,
        'cancelledAt': Timestamp.fromDate(DateTime.now()),
        'cancellationReason': reason,
      });

      return CashPaymentResult(
        success: true,
        paymentId: paymentId,
        message: 'Paiement annulé',
      );
    } catch (e) {
      AppLogger.info('Erreur lors de l\'annulation du paiement: $e');
      return CashPaymentResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        paymentId: paymentId,
        reference: null,
      );
    }
  }

  /// Vérifier le statut d'un paiement en espèces
  Future<CashPaymentStatusInfo> checkCashPaymentState(String paymentId) async {
    try {
      final paymentDoc = await _cashPaymentsCollection.doc(paymentId).get();
      if (!paymentDoc.exists) {
        return CashPaymentStatusInfo(
          status: CashPaymentState.failed,
          message: 'Paiement non trouvé',
        );
      }

      final payment = CashPayment.fromFirestore(paymentDoc);

      // Vérifier si le paiement a expiré
      if (payment.status == CashPaymentState.pending &&
          DateTime.now().isAfter(payment.expiresAt)) {
        await _cashPaymentsCollection.doc(paymentId).update({
          'status': CashPaymentState.expired.name,
          'expiredAt': Timestamp.fromDate(DateTime.now()),
        });

        return CashPaymentStatusInfo(
          status: CashPaymentState.expired,
          message: 'Paiement expiré',
        );
      }

      return CashPaymentStatusInfo(
        status: payment.status,
        message: _getStatusMessage(payment.status),
        payment: payment,
      );
    } catch (e) {
      AppLogger.info('Erreur lors de la vérification du statut: $e');
      return CashPaymentStatusInfo(
        status: CashPaymentState.failed,
        message: 'Erreur technique: $e',
      );
    }
  }

  /// Obtenir la liste des paiements d'un utilisateur
  Future<List<CashPayment>> getUserCashPayments(String userId) async {
    try {
      final snapshot = await _cashPaymentsCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CashPayment.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération des paiements: $e');
      return [];
    }
  }

  /// Obtenir tous les paiements en attente (pour admin)
  Future<List<CashPayment>> getPendingCashPayments() async {
    try {
      final snapshot = await _cashPaymentsCollection
          .where('status', isEqualTo: CashPaymentState.pending.name)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CashPayment.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la récupération des paiements en attente: $e',
      );
      return [];
    }
  }

  /// Obtenir les points de paiement disponibles
  List<PaymentPoint> getAvailablePaymentPoints() {
    return CashPaymentConfig.paymentPoints;
  }

  /// Obtenir les points de paiement par région
  List<PaymentPoint> getPaymentPointsByRegion(String region) {
    return CashPaymentConfig.paymentPoints
        .where((point) => point.region.toLowerCase() == region.toLowerCase())
        .toList();
  }

  /// Obtenir les points de paiement par type
  List<PaymentPoint> getPaymentPointsByType(PaymentPointType type) {
    return CashPaymentConfig.paymentPoints
        .where((point) => point.type == type)
        .toList();
  }

  /// Obtenir le point de paiement le plus proche (simulation)
  PaymentPoint? getNearestPaymentPoint(double userLat, double userLng) {
    PaymentPoint? nearest;
    double minDistance = double.infinity;

    for (final point in CashPaymentConfig.paymentPoints) {
      final distance = _calculateDistance(
        userLat,
        userLng,
        point.coordinates['lat']!,
        point.coordinates['lng']!,
      );

      if (distance < minDistance) {
        minDistance = distance;
        nearest = point;
      }
    }

    return nearest;
  }

  /// Obtenir un point de paiement spécifique
  PaymentPoint? getPaymentPoint(String pointId) {
    try {
      return CashPaymentConfig.paymentPoints.firstWhere(
        (point) => point.id == pointId,
      );
    } catch (e) {
      return null;
    }
  }

  /// Valider une référence de paiement
  Future<bool> validateReference(String reference) async {
    try {
      final snapshot = await _cashPaymentsCollection
          .where('reference', isEqualTo: reference)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      AppLogger.info('Erreur lors de la validation de la référence: $e');
      return false;
    }
  }

  /// Générer les instructions de paiement
  List<String> _generateCashPaymentInstructions(CashPayment payment) {
    final point = payment.paymentPoint;
    return [
      '1. Rendez-vous au point de paiement: ${point.name}',
      '2. Adresse: ${point.address}, ${point.city}',
      '3. Horaires d\'ouverture: ${point.openingHours}',
      '4. Contact: ${point.phone}',
      '5. Mentionnez obligatoirement votre référence: ${payment.reference}',
      '6. Payez le montant requis: ${payment.amount.toStringAsFixed(2)} ${payment.currency}',
      '7. Conservez précieusement votre reçu de paiement',
      '8. Votre abonnement sera activé dans les 24-48h suivant le paiement',
      '9. En cas de problème, contactez le support: ${PaymentConfig.supportPhone}',
    ];
  }

  /// Envoyer les instructions par email (simulation)
  Future<void> _sendCashPaymentInstructions(
    String userId,
    CashPayment payment,
  ) async {
    try {
      // Récupérer les infos utilisateur
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userEmail = userDoc.data()?['email'] as String?;

      if (userEmail != null) {
        // Simuler l'envoi d'email
        AppLogger.info(
          '📧 Email envoyé à $userEmail avec les instructions de paiement',
        );

        // En production, utiliser un service d'email
        // await EmailService.sendCashPaymentInstructions(userEmail, payment);
      }
    } catch (e) {
      AppLogger.info('Erreur lors de l\'envoi des instructions: $e');
    }
  }

  /// Notifier l'utilisateur de la confirmation (simulation)
  Future<void> _notifyCashPaymentConfirmation(
    String userId,
    CashPayment payment,
  ) async {
    try {
      // Récupérer les infos utilisateur
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userEmail = userDoc.data()?['email'] as String?;

      if (userEmail != null) {
        // Simuler l'envoi de notification
        AppLogger.info('📧 Notification de confirmation envoyée à $userEmail');

        // En production:
        // await EmailService.sendCashPaymentConfirmation(userEmail, payment);
        // await PushNotificationService.send(userId, 'Paiement confirmé', 'Votre abonnement a été activé');
      }
    } catch (e) {
      AppLogger.info('Erreur lors de la notification: $e');
    }
  }

  /// Obtenir le point de paiement par défaut
  PaymentPoint _getDefaultPaymentPoint() {
    // Retourner l'agence principale de Dakar
    return CashPaymentConfig.paymentPoints.firstWhere(
      (point) => point.id == 'dakar-plateau',
    );
  }

  /// Générer une référence unique
  String _generateCashPaymentReference() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(9999);
    return '${CashPaymentConfig.referencePrefix}$timestamp$random';
  }

  /// Calculer la distance entre deux points (formule de Haversine)
  double _calculateDistance(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double earthRadius = 6371; // km

    final double dLat = _toRadians(lat2 - lat1);
    final double dLng = _toRadians(lng2 - lng1);

    final double a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            (sin(dLng / 2) * sin(dLng / 2));

    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * (pi / 180);
  }

  /// Obtenir le message de statut
  String _getStatusMessage(CashPaymentState status) {
    switch (status) {
      case CashPaymentState.pending:
        return 'En attente de paiement';
      case CashPaymentState.completed:
        return 'Paiement reçu et confirmé';
      case CashPaymentState.cancelled:
        return 'Paiement annulé';
      case CashPaymentState.expired:
        return 'Paiement expiré';
      case CashPaymentState.failed:
        return 'Paiement échoué';
    }
  }

  /// Calculer les frais de paiement
  double calculateFees(double amount) {
    return amount * CashPaymentConfig.fees;
  }

  /// Obtenir le temps de traitement
  String getProcessingTime() {
    return CashPaymentConfig.processingTime;
  }

  /// Vérifier si un montant est valide
  bool validateAmount(double amount) {
    return amount >= CashPaymentConfig.minAmount &&
        amount <= CashPaymentConfig.maxAmount;
  }

  /// Nettoyer les paiements expirés (tâche planifiée)
  Future<void> cleanupExpiredPayments() async {
    try {
      final now = DateTime.now();
      final snapshot = await _cashPaymentsCollection
          .where('status', isEqualTo: CashPaymentState.pending.name)
          .where('expiresAt', isLessThan: now)
          .get();

      for (final doc in snapshot.docs) {
        await _cashPaymentsCollection.doc(doc.id).update({
          'status': CashPaymentState.expired.name,
          'expiredAt': Timestamp.fromDate(now),
        });
      }

      AppLogger.info(
        '🧹 Nettoyage de ${snapshot.docs.length} paiements en espèces expirés',
      );
    } catch (e) {
      AppLogger.info('Erreur lors du nettoyage des paiements expirés: $e');
    }
  }

  /// Obtenir les statistiques des paiements (pour admin)
  Future<CashPaymentStats> getPaymentStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _cashPaymentsCollection;

      if (startDate != null) {
        query = query.where(
          'createdAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        );
      }

      if (endDate != null) {
        query = query.where(
          'createdAt',
          isLessThanOrEqualTo: Timestamp.fromDate(endDate),
        );
      }

      final snapshot = await query.get();
      final payments = snapshot.docs
          .map((doc) => CashPayment.fromFirestore(doc))
          .toList();

      final totalAmount = payments.fold<double>(
        0,
        (total, payment) => total + payment.amount,
      );
      final completedPayments = payments
          .where((p) => p.status == CashPaymentState.completed)
          .length;
      final pendingPayments = payments
          .where((p) => p.status == CashPaymentState.pending)
          .length;

      return CashPaymentStats(
        totalPayments: payments.length,
        totalAmount: totalAmount,
        completedPayments: completedPayments,
        pendingPayments: pendingPayments,
        averageAmount: payments.isNotEmpty ? totalAmount / payments.length : 0,
      );
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération des statistiques: $e');
      return CashPaymentStats(
        totalPayments: 0,
        totalAmount: 0,
        completedPayments: 0,
        pendingPayments: 0,
        averageAmount: 0,
      );
    }
  }
}

// Classes de modèle pour les paiements en espèces

enum CashPaymentState { pending, completed, cancelled, expired, failed }

class CashPayment {
  final String id;
  final String userId;
  final double amount;
  final String currency;
  final String description;
  final String reference;
  final CashPaymentState status;
  final PaymentPoint paymentPoint;
  final String? subscriptionId;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? confirmedAt;
  final DateTime? cancelledAt;
  final DateTime? expiredAt;
  final String? confirmedBy;
  final String? confirmationNote;
  final double? actualAmount;
  final String? receiptNumber;
  final String? proofDocumentUrl;
  final String? cancellationReason;

  CashPayment({
    required this.id,
    required this.userId,
    required this.amount,
    required this.currency,
    required this.description,
    required this.reference,
    required this.status,
    required this.paymentPoint,
    this.subscriptionId,
    required this.createdAt,
    required this.expiresAt,
    this.confirmedAt,
    this.cancelledAt,
    this.expiredAt,
    this.confirmedBy,
    this.confirmationNote,
    this.actualAmount,
    this.receiptNumber,
    this.proofDocumentUrl,
    this.cancellationReason,
  });

  factory CashPayment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Recréer l'objet PaymentPoint
    final pointData = data['paymentPoint'] as Map<String, dynamic>;
    final paymentPoint = PaymentPoint(
      id: pointData['id'],
      name: pointData['name'],
      address: pointData['address'],
      city: pointData['city'],
      region: pointData['region'],
      coordinates: Map<String, double>.from(pointData['coordinates']),
      phone: pointData['phone'],
      email: pointData['email'],
      openingHours: pointData['openingHours'],
      services: List<String>.from(pointData['services']),
      maxAmount: pointData['maxAmount'],
      type: PaymentPointType.values.firstWhere(
        (e) => e.name == pointData['type'],
        orElse: () => PaymentPointType.agency,
      ),
    );

    return CashPayment(
      id: doc.id,
      userId: data['userId'],
      amount: (data['amount'] ?? 0).toDouble(),
      currency: data['currency'],
      description: data['description'],
      reference: data['reference'],
      status: CashPaymentState.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => CashPaymentState.pending,
      ),
      paymentPoint: paymentPoint,
      subscriptionId: data['subscriptionId'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      expiresAt: (data['expiresAt'] as Timestamp).toDate(),
      confirmedAt: data['confirmedAt'] != null
          ? (data['confirmedAt'] as Timestamp).toDate()
          : null,
      cancelledAt: data['cancelledAt'] != null
          ? (data['cancelledAt'] as Timestamp).toDate()
          : null,
      expiredAt: data['expiredAt'] != null
          ? (data['expiredAt'] as Timestamp).toDate()
          : null,
      confirmedBy: data['confirmedBy'],
      confirmationNote: data['confirmationNote'],
      actualAmount: data['actualAmount']?.toDouble(),
      receiptNumber: data['receiptNumber'],
      proofDocumentUrl: data['proofDocumentUrl'],
      cancellationReason: data['cancellationReason'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'amount': amount,
      'currency': currency,
      'description': description,
      'reference': reference,
      'status': status.name,
      'paymentPoint': {
        'id': paymentPoint.id,
        'name': paymentPoint.name,
        'address': paymentPoint.address,
        'city': paymentPoint.city,
        'region': paymentPoint.region,
        'coordinates': paymentPoint.coordinates,
        'phone': paymentPoint.phone,
        'email': paymentPoint.email,
        'openingHours': paymentPoint.openingHours,
        'services': paymentPoint.services,
        'maxAmount': paymentPoint.maxAmount,
        'type': paymentPoint.type.name,
      },
      'subscriptionId': subscriptionId,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'confirmedAt': confirmedAt != null
          ? Timestamp.fromDate(confirmedAt!)
          : null,
      'cancelledAt': cancelledAt != null
          ? Timestamp.fromDate(cancelledAt!)
          : null,
      'expiredAt': expiredAt != null ? Timestamp.fromDate(expiredAt!) : null,
      'confirmedBy': confirmedBy,
      'confirmationNote': confirmationNote,
      'actualAmount': actualAmount,
      'receiptNumber': receiptNumber,
      'proofDocumentUrl': proofDocumentUrl,
      'cancellationReason': cancellationReason,
    };
  }
}

class CashPaymentResult {
  final bool success;
  final String? errorMessage;
  final String? paymentId;
  final String? reference;
  final PaymentPoint? paymentPoint;
  final String? message;
  final List<String>? instructions;

  CashPaymentResult({
    required this.success,
    this.errorMessage,
    this.paymentId,
    this.reference,
    this.paymentPoint,
    this.message,
    this.instructions,
  });
}

class CashPaymentStatusInfo {
  final CashPaymentState status;
  final String message;
  final CashPayment? payment;

  CashPaymentStatusInfo({
    required this.status,
    required this.message,
    this.payment,
  });
}

class CashPaymentStats {
  final int totalPayments;
  final double totalAmount;
  final int completedPayments;
  final int pendingPayments;
  final double averageAmount;

  CashPaymentStats({
    required this.totalPayments,
    required this.totalAmount,
    required this.completedPayments,
    required this.pendingPayments,
    required this.averageAmount,
  });
}
