# Compte rendu — WO-03 Synchronisation hors ligne des écritures PME

- **Date :** 2026-12-11
- **Statut :** Implémenté et publié en PR brouillon pour revue.
- **Branche :** `codex/wo-03-outbox-hardening`, créée depuis `origin/main` synchronisée.
- **Commits :** `776f23f feat(wo-03): add offline business journal outbox` (seul commit fonctionnel retenu de la branche PR #14); `683d518 fix(wo-03): encrypt and isolate offline journal outbox`.
- **PR WO-13 :** #17 ouverte; le présent travail est limité à WO-03.
- **PR WO-03 :** [#18, brouillon vers `main`](https://github.com/konateelhadjiibrahim9-rgb/Fintrace_Green/pull/18).

## Changements

- Chaque compte Firebase écrit dans sa propre boîte Hive chiffrée AES-256. La clé aléatoire de 32 octets est conservée dans `flutter_secure_storage`; son identifiant local contient l’empreinte SHA-256 de l’UID, jamais l’UID brut.
- L’absence ou l’invalidité d’une clé existante bloque l’ouverture. Aucun repli vers du texte clair n’est prévu.
- Les éléments de la file portent `ownerUid`; le provider est reconstruit à chaque changement de session, vide son état dès que l’UID change, et vérifie la session avant les opérations et les envois. Le repository contrôle l’UID attendu avant et après l’obtention du jeton. Ces gardes ferment une course locale et ne remplacent pas l’autorisation backend.
- Les clés d’idempotence restent stables aux retries et après redémarrage. Une correction de conflit crée une nouvelle écriture et une nouvelle clé. Le transfert conserve la caisse cible et passe par l’endpoint existant.
- La file legacy sans UID est transférée par élément dans une quarantaine Hive chiffrée. Chaque copie est relue avant suppression de l’entrée en clair, puis la boîte legacy est compactée. Ces éléments ne sont pas automatiquement présentés dans la file active ni envoyés.
- La revue d’un élément legacy nécessite un appel explicite et un contrôle d’accès métier; la reprise répète le contrôle et conserve l’idempotency key. **Aucune UI de revendication n’est ajoutée** : un ancien élément sans UID ne permet pas d’établir son propriétaire, et une interface pourrait faire attribuer à tort les données d’un ancien compte. Une interface demandera une décision produit sur la preuve de propriété et l’abandon.
- Aucun changement backend, de règles Firestore, de contrat API ou d’administration. Le backend WO-02 conserve son autorisation et sa transaction atomique.

## Fichiers WO-03

- `lib/data/services/business_journal_outbox_service.dart`
- `lib/data/models/business_journal_outbox_item.dart`
- `lib/data/repositories/business_ledger_repository.dart`
- `lib/presentation/providers/business_ledger_provider.dart`
- `test/business_journal_outbox_test.dart`
- `pubspec.yaml` (dépendance directe `crypto` pour l’empreinte UID)
- `pubspec.lock` est resté propre et n’est pas inclus.
- `docs/work-orders/WO-03.md`
- `docs/implementations/2026-12-11-wo-03-offline-journal-sync.md`

## Vérifications

- `dart format` sur les cinq fichiers Dart concernés : réussi, aucun fichier à reformater au dernier passage.
- `dart analyze` sur service, modèle, repository, provider et test ciblés : **No issues found**, code 0.
- `flutter test --no-pub test/business_journal_outbox_test.dart` : **6 tests passés**, code 0 (chiffrement, isolation UID/session, clé manquante, quarantaine/revue/reprise, retry transfert/idempotence, correction de conflit).
- `git diff --check` : réussi.
- `flutter analyze --no-pub` complet a été interrompu après plus d’une minute sans diagnostic; l’analyse ciblée ci-dessus a terminé.
- Le test backend `business-ledger.service.test.js` n’a pas été exécuté : Jest est absent de l’installation locale. `npx` a proposé d’installer Jest; la commande a été interrompue sans installer de dépendance.
- La transaction backend a été vérifiée statiquement dans `backend/src/services/business-ledger.service.js` (`db.runTransaction`); aucun test d’atomicité backend n’est revendiqué comme exécuté.

## Limites

- La quarantaine permet une revue et une reprise explicites via le service, mais pas depuis un parcours UI. L’attribution de données legacy demande une décision produit.
- Une perte de la clé sécurisée rend la boîte chiffrée illisible et bloque l’application de cette file; aucune récupération en clair n’est faite.
- La compaction Hive réduit les anciennes copies logiques mais ne garantit pas l’effacement physique des blocs sur mémoire flash.
