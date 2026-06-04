import 'dart:async';
import '../../core/utils/app_logger.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/payment_config.dart';

/// Service de gestion des virements bancaires pour les abonnements Premium
/// Gère les coordonnées bancaires, références et confirmations
class BankTransferService {
  static final BankTransferService _instance = BankTransferService._internal();
  factory BankTransferService() => _instance;
  BankTransferService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Références aux collections
  CollectionReference get _bankTransfersCollection =>
      _firestore.collection('bank_transfers');

  /// Initier un paiement par virement bancaire
  Future<BankTransferResult> initiateTransfer({
    required String userId,
    required double amount,
    required String currency,
    required String description,
    required String subscriptionId,
    String? selectedBankId,
  }) async {
    try {
      // Validation du montant
      if (amount < BankTransferConfig.minAmount ||
          amount > BankTransferConfig.maxAmount) {
        return BankTransferResult(
          success: false,
          errorMessage:
              'Montant invalide. Min: ${BankTransferConfig.minAmount}, Max: ${BankTransferConfig.maxAmount}',
          transferId: null,
          reference: null,
        );
      }

      // Sélectionner le compte bancaire (utilise le premier par défaut ou celui spécifié)
      final bankAccount = selectedBankId != null
          ? BankTransferConfig.bankAccounts.firstWhere(
              (account) => account.iban.contains(selectedBankId),
            )
          : BankTransferConfig.bankAccounts.first;

      // Générer une référence unique
      final reference = _generateTransferReference();
      final transferId = _bankTransfersCollection.doc().id;

      // Créer l'enregistrement du virement
      final bankTransfer = BankTransfer(
        id: transferId,
        userId: userId,
        amount: amount,
        currency: currency,
        description: description,
        reference: reference,
        status: TransferStatus.pending,
        bankAccount: bankAccount,
        subscriptionId: subscriptionId,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(
          const Duration(days: 3),
        ), // Expire après 3 jours
      );

      // Sauvegarder dans Firestore
      await _bankTransfersCollection
          .doc(transferId)
          .set(bankTransfer.toFirestore());

      // Envoyer les instructions par email (simulation)
      await _sendTransferInstructions(userId, bankTransfer);

      return BankTransferResult(
        success: true,
        transferId: transferId,
        reference: reference,
        bankDetails: bankAccount,
        message: 'Veuillez effectuer le virement avec la référence: $reference',
        instructions: _generateTransferInstructions(bankTransfer),
      );
    } catch (e) {
      AppLogger.info('Erreur lors de l\'initiation du virement: $e');
      return BankTransferResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        transferId: null,
        reference: null,
      );
    }
  }

  /// Confirmer la réception d'un virement
  Future<BankTransferResult> confirmTransfer({
    required String transferId,
    required String adminUserId,
    required String confirmationNote,
    double? actualAmount,
    String? proofDocumentUrl,
  }) async {
    try {
      final transferDoc = await _bankTransfersCollection.doc(transferId).get();
      if (!transferDoc.exists) {
        return BankTransferResult(
          success: false,
          errorMessage: 'Virement non trouvé',
          transferId: transferId,
          reference: null,
        );
      }

      final transfer = BankTransfer.fromFirestore(transferDoc);

      // Mettre à jour le statut
      await _bankTransfersCollection.doc(transferId).update({
        'status': TransferStatus.completed.name,
        'confirmedAt': Timestamp.fromDate(DateTime.now()),
        'confirmedBy': adminUserId,
        'confirmationNote': confirmationNote,
        'actualAmount': actualAmount ?? transfer.amount,
        'proofDocumentUrl': proofDocumentUrl,
      });

      // Notifier l'utilisateur
      await _notifyTransferConfirmation(transfer.userId, transfer);

      return BankTransferResult(
        success: true,
        transferId: transferId,
        reference: transfer.reference,
        message: 'Virement confirmé avec succès',
      );
    } catch (e) {
      AppLogger.info('Erreur lors de la confirmation du virement: $e');
      return BankTransferResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        transferId: transferId,
        reference: null,
      );
    }
  }

  /// Annuler un virement expiré
  Future<BankTransferResult> cancelTransfer({
    required String transferId,
    required String reason,
  }) async {
    try {
      final transferDoc = await _bankTransfersCollection.doc(transferId).get();
      if (!transferDoc.exists) {
        return BankTransferResult(
          success: false,
          errorMessage: 'Virement non trouvé',
          transferId: transferId,
          reference: null,
        );
      }

      await _bankTransfersCollection.doc(transferId).update({
        'status': TransferStatus.cancelled.name,
        'cancelledAt': Timestamp.fromDate(DateTime.now()),
        'cancellationReason': reason,
      });

      return BankTransferResult(
        success: true,
        transferId: transferId,
        message: 'Virement annulé',
      );
    } catch (e) {
      AppLogger.info('Erreur lors de l\'annulation du virement: $e');
      return BankTransferResult(
        success: false,
        errorMessage: 'Erreur technique: $e',
        transferId: transferId,
        reference: null,
      );
    }
  }

  /// Vérifier le statut d'un virement
  Future<BankTransferStatus> checkTransferStatus(String transferId) async {
    try {
      final transferDoc = await _bankTransfersCollection.doc(transferId).get();
      if (!transferDoc.exists) {
        return BankTransferStatus(
          status: TransferStatus.failed,
          message: 'Virement non trouvé',
        );
      }

      final transfer = BankTransfer.fromFirestore(transferDoc);

      // Vérifier si le virement a expiré
      if (transfer.status == TransferStatus.pending &&
          DateTime.now().isAfter(transfer.expiresAt)) {
        await _bankTransfersCollection.doc(transferId).update({
          'status': TransferStatus.expired.name,
          'expiredAt': Timestamp.fromDate(DateTime.now()),
        });

        return BankTransferStatus(
          status: TransferStatus.expired,
          message: 'Virement expiré',
        );
      }

      return BankTransferStatus(
        status: transfer.status,
        message: _getStatusMessage(transfer.status),
        transfer: transfer,
      );
    } catch (e) {
      AppLogger.info('Erreur lors de la vérification du statut: $e');
      return BankTransferStatus(
        status: TransferStatus.failed,
        message: 'Erreur technique: $e',
      );
    }
  }

  /// Obtenir la liste des virements d'un utilisateur
  Future<List<BankTransfer>> getUserTransfers(String userId) async {
    try {
      final snapshot = await _bankTransfersCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => BankTransfer.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info('Erreur lors de la récupération des virements: $e');
      return [];
    }
  }

  /// Obtenir tous les virements en attente (pour admin)
  Future<List<BankTransfer>> getPendingTransfers() async {
    try {
      final snapshot = await _bankTransfersCollection
          .where('status', isEqualTo: TransferStatus.pending.name)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => BankTransfer.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.info(
        'Erreur lors de la récupération des virements en attente: $e',
      );
      return [];
    }
  }

  /// Obtenir les coordonnées bancaires disponibles
  List<BankAccount> getAvailableBankAccounts() {
    return BankTransferConfig.bankAccounts;
  }

  /// Obtenir un compte bancaire spécifique
  BankAccount? getBankAccount(String bankId) {
    try {
      return BankTransferConfig.bankAccounts.firstWhere(
        (account) => account.iban.contains(bankId),
      );
    } catch (e) {
      return null;
    }
  }

  /// Valider une référence de virement
  Future<bool> validateReference(String reference) async {
    try {
      final snapshot = await _bankTransfersCollection
          .where('reference', isEqualTo: reference)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      AppLogger.info('Erreur lors de la validation de la référence: $e');
      return false;
    }
  }

  /// Générer les instructions de virement
  List<String> _generateTransferInstructions(BankTransfer transfer) {
    final bank = transfer.bankAccount;
    return [
      '1. Connectez-vous à votre application bancaire ou rendez-vous à votre agence',
      '2. Choisissez l\'option "Virement bancaire" ou "Transfer"',
      '3. Saisissez les coordonnées du bénéficiaire:',
      '   • Banque: ${bank.bankName}',
      '   • Nom du bénéficiaire: ${bank.accountName}',
      '   • Numéro de compte: ${bank.accountNumber}',
      '   • IBAN: ${bank.iban}',
      '4. Saisissez le montant: ${transfer.amount.toStringAsFixed(2)} ${transfer.currency}',
      '5. Dans la référence ou motif, indiquez obligatoirement: ${transfer.reference}',
      '6. Confirmez le virement',
      '7. Conservez le reçu de confirmation',
      '8. Le paiement sera validé dans un délai de 1-2 jours ouvrables',
    ];
  }

  /// Envoyer les instructions par email (simulation)
  Future<void> _sendTransferInstructions(
    String userId,
    BankTransfer transfer,
  ) async {
    try {
      // Récupérer les infos utilisateur
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userEmail = userDoc.data()?['email'] as String?;

      if (userEmail != null) {
        // Simuler l'envoi d'email
        AppLogger.info(
          '📧 Email envoyé à $userEmail avec les instructions de virement',
        );

        // En production, utiliser un service d'email comme SendGrid, Mailgun, etc.
        // await EmailService.sendTransferInstructions(userEmail, transfer);
      }
    } catch (e) {
      AppLogger.info('Erreur lors de l\'envoi des instructions: $e');
    }
  }

  /// Notifier l'utilisateur de la confirmation (simulation)
  Future<void> _notifyTransferConfirmation(
    String userId,
    BankTransfer transfer,
  ) async {
    try {
      // Récupérer les infos utilisateur
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userEmail = userDoc.data()?['email'] as String?;

      if (userEmail != null) {
        // Simuler l'envoi de notification
        AppLogger.info('📧 Notification de confirmation envoyée à $userEmail');

        // En production:
        // await EmailService.sendTransferConfirmation(userEmail, transfer);
        // await PushNotificationService.send(userId, 'Virement confirmé', 'Votre abonnement a été activé');
      }
    } catch (e) {
      AppLogger.info('Erreur lors de la notification: $e');
    }
  }

  /// Générer une référence unique
  String _generateTransferReference() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(9999);
    return '${BankTransferConfig.referencePrefix}$timestamp$random';
  }

  /// Obtenir le message de statut
  String _getStatusMessage(TransferStatus status) {
    switch (status) {
      case TransferStatus.pending:
        return 'En attente de réception';
      case TransferStatus.completed:
        return 'Virement reçu et confirmé';
      case TransferStatus.cancelled:
        return 'Virement annulé';
      case TransferStatus.expired:
        return 'Virement expiré';
      case TransferStatus.failed:
        return 'Virement échoué';
    }
  }

  /// Calculer les frais de virement
  double calculateFees(double amount) {
    return amount * BankTransferConfig.fees;
  }

  /// Obtenir le temps de traitement
  String getProcessingTime() {
    return BankTransferConfig.processingTime;
  }

  /// Vérifier si un montant est valide
  bool validateAmount(double amount) {
    return amount >= BankTransferConfig.minAmount &&
        amount <= BankTransferConfig.maxAmount;
  }

  /// Nettoyer les virements expirés (tâche planifiée)
  Future<void> cleanupExpiredTransfers() async {
    try {
      final now = DateTime.now();
      final snapshot = await _bankTransfersCollection
          .where('status', isEqualTo: TransferStatus.pending.name)
          .where('expiresAt', isLessThan: now)
          .get();

      for (final doc in snapshot.docs) {
        await _bankTransfersCollection.doc(doc.id).update({
          'status': TransferStatus.expired.name,
          'expiredAt': Timestamp.fromDate(now),
        });
      }

      AppLogger.info(
        '🧹 Nettoyage de ${snapshot.docs.length} virements expirés',
      );
    } catch (e) {
      AppLogger.info('Erreur lors du nettoyage des virements expirés: $e');
    }
  }
}

// Classes de modèle pour les virements bancaires

enum TransferStatus { pending, completed, cancelled, expired, failed }

class BankTransfer {
  final String id;
  final String userId;
  final double amount;
  final String currency;
  final String description;
  final String reference;
  final TransferStatus status;
  final BankAccount bankAccount;
  final String? subscriptionId;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? confirmedAt;
  final DateTime? cancelledAt;
  final DateTime? expiredAt;
  final String? confirmedBy;
  final String? confirmationNote;
  final double? actualAmount;
  final String? proofDocumentUrl;
  final String? cancellationReason;

  BankTransfer({
    required this.id,
    required this.userId,
    required this.amount,
    required this.currency,
    required this.description,
    required this.reference,
    required this.status,
    required this.bankAccount,
    this.subscriptionId,
    required this.createdAt,
    required this.expiresAt,
    this.confirmedAt,
    this.cancelledAt,
    this.expiredAt,
    this.confirmedBy,
    this.confirmationNote,
    this.actualAmount,
    this.proofDocumentUrl,
    this.cancellationReason,
  });

  factory BankTransfer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Recréer l'objet BankAccount
    final bankAccountData = data['bankAccount'] as Map<String, dynamic>;
    final bankAccount = BankAccount(
      bankName: bankAccountData['bankName'],
      accountName: bankAccountData['accountName'],
      accountNumber: bankAccountData['accountNumber'],
      rib: bankAccountData['rib'],
      swiftCode: bankAccountData['swiftCode'],
      iban: bankAccountData['iban'],
      currency: bankAccountData['currency'],
      country: bankAccountData['country'],
      city: bankAccountData['city'],
      address: bankAccountData['address'],
      phone: bankAccountData['phone'],
      email: bankAccountData['email'],
    );

    return BankTransfer(
      id: doc.id,
      userId: data['userId'],
      amount: (data['amount'] ?? 0).toDouble(),
      currency: data['currency'],
      description: data['description'],
      reference: data['reference'],
      status: TransferStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => TransferStatus.pending,
      ),
      bankAccount: bankAccount,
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
      'bankAccount': {
        'bankName': bankAccount.bankName,
        'accountName': bankAccount.accountName,
        'accountNumber': bankAccount.accountNumber,
        'rib': bankAccount.rib,
        'swiftCode': bankAccount.swiftCode,
        'iban': bankAccount.iban,
        'currency': bankAccount.currency,
        'country': bankAccount.country,
        'city': bankAccount.city,
        'address': bankAccount.address,
        'phone': bankAccount.phone,
        'email': bankAccount.email,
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
      'proofDocumentUrl': proofDocumentUrl,
      'cancellationReason': cancellationReason,
    };
  }
}

class BankTransferResult {
  final bool success;
  final String? errorMessage;
  final String? transferId;
  final String? reference;
  final BankAccount? bankDetails;
  final String? message;
  final List<String>? instructions;

  BankTransferResult({
    required this.success,
    this.errorMessage,
    this.transferId,
    this.reference,
    this.bankDetails,
    this.message,
    this.instructions,
  });
}

class BankTransferStatus {
  final TransferStatus status;
  final String message;
  final BankTransfer? transfer;

  BankTransferStatus({
    required this.status,
    required this.message,
    this.transfer,
  });
}
