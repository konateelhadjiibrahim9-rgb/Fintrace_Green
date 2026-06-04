import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/core/utils/app_logger.dart';
import 'package:fin_trace/data/repositories/account_repository.dart';

class TransactionAccountMigrationService {
  static const String _migrationId = 'transactionAccountId_v1';

  final FirebaseFirestore _firestore;
  final AccountRepository _accountRepository;

  TransactionAccountMigrationService({
    FirebaseFirestore? firestore,
    AccountRepository? accountRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _accountRepository = accountRepository ?? AccountRepository();

  Future<bool> migrateMissingAccountId({required String userId}) async {
    final defaultAccount = await _accountRepository.getDefaultAccount(userId);
    if (defaultAccount == null) {
      AppLogger.info('⚠️ Migration accountId ignorée: aucun compte par défaut');
      return false;
    }

    final migrationRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('migrations')
        .doc(_migrationId);

    final migrationSnap = await migrationRef.get();
    if (migrationSnap.exists) {
      final data = migrationSnap.data();
      final done = (data?['done'] as bool?) ?? false;
      if (done) {
        return false;
      }
    }

    AppLogger.info('🔄 Migration accountId (backfill) démarrée');

    final txCollection = _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions');

    final missingTransactions = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

    final nullSnap = await txCollection.where('accountId', isNull: true).get();
    missingTransactions.addAll(nullSnap.docs);

    final emptySnap = await txCollection
        .where('accountId', isEqualTo: '')
        .get();
    missingTransactions.addAll(
      emptySnap.docs.where(
        (d) => !missingTransactions.any((x) => x.id == d.id),
      ),
    );

    if (missingTransactions.isEmpty) {
      await migrationRef.set({
        'done': true,
        'doneAt': FieldValue.serverTimestamp(),
        'updatedCount': 0,
      }, SetOptions(merge: true));
      AppLogger.info('✅ Migration accountId: rien à migrer');
      return true;
    }

    var updatedCount = 0;

    for (var i = 0; i < missingTransactions.length; i += 450) {
      final batch = _firestore.batch();
      final chunk = missingTransactions.skip(i).take(450);

      for (final doc in chunk) {
        batch.update(doc.reference, {'accountId': defaultAccount.id});
        updatedCount++;
      }

      await batch.commit();
    }

    await migrationRef.set({
      'done': true,
      'doneAt': FieldValue.serverTimestamp(),
      'updatedCount': updatedCount,
      'defaultAccountId': defaultAccount.id,
    }, SetOptions(merge: true));

    AppLogger.info(
      '✅ Migration accountId terminée: $updatedCount transaction(s) mises à jour',
    );
    return true;
  }
}
