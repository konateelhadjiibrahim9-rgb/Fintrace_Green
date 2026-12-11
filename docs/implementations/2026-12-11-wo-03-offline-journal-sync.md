# WO-03 — Outbox hors ligne et synchronisation du journal PME

- **Date :** 2026-12-11
- **Branche :** `feat/wo-03-offline-journal-sync`
- **Base :** `b9b12fe` (branche créée depuis `main`)
- **Statut :** implémentation validée et publiée sur la branche ; code `03a097a`, commit documentaire à inscrire après création
- **Objectif AEJ :** persister les écritures PME hors ligne en F CFA et les synchroniser sans doublons après reconnexion.

## Fichiers créés ou modifiés

- `lib/data/models/business_journal_outbox_item.dart` — représentation persistée d’une commande, payload, identifiants, statut et tentatives.
- `lib/data/services/business_journal_outbox_service.dart` — boîte Hive dédiée, reprise des éléments laissés en `syncing`, rejeu ordonné, classification des erreurs, retry et création d’une correction de conflit.
- `lib/data/repositories/business_ledger_repository.dart` — envoi d’un élément d’outbox vers l’API avec la clé d’idempotence enregistrée.
- `lib/presentation/providers/business_ledger_provider.dart` — état Riverpod, observation de la connectivité, synchronisation au démarrage/reconnexion et actions manuelles.
- `lib/presentation/screens/businesses/business_ledger_screen.dart` — états hors ligne/en cours/échec/conflit, retry, correction et libellé distinguant l’enregistrement local du succès serveur.
- `lib/main.dart` — garde le contrôleur de synchronisation actif pendant toute la session au premier plan.
- `test/business_journal_outbox_test.dart` — tests de persistance, rejeu, redémarrage, erreurs et conflit.
- `docs/work-orders/WO-03.md` — cadrage retenu, état et résultats.
- `docs/implementations/2026-12-11-wo-03-offline-journal-sync.md` — ce compte rendu.

## Décisions techniques

- L’outbox utilise Hive, déjà présent pour la file de synchronisation des transactions. Le nom de boîte versionné est `business_journal_outbox_v1`.
- Chaque écriture reçoit un UUID distinct et une `Idempotency-Key` UUID créée avant l’envoi. La commande, le `businessId`, les tentatives et l’état sont persistés. La même clé est réutilisée à chaque reprise ; une correction crée une nouvelle commande et une nouvelle clé, en conservant l’original conflictuel.
- Le contrôleur écoute `connectivity_plus`, rejoue les commandes `pending` dans l’ordre et est instancié au démarrage de l’application. Les réponses `409` deviennent des conflits ; les autres réponses `4xx` deviennent des échecs manuels ; les erreurs réseau/serveur restent en attente d’une nouvelle reconnexion.
- Aucun code backend n’a été modifié : la transaction Firestore WO-02 enregistre déjà atomiquement l’écriture, les soldes et le document d’idempotence avec empreinte et réponse. Son test couvre le rejeu unique et les collisions/confits `409`.
- Le périmètre offline reste limité à la création d’écritures du journal ; les opérations de caisse ne sont pas mises en file.

## Tests et commandes exécutés

- `flutter test --no-pub test/business_journal_outbox_test.dart` : **4 tests passés**.
- `flutter test --no-pub` : **117 tests passés**, sortie `All tests passed!`.
- `npm test -- --runInBand` (`backend/`) : **26 suites passées, 3 suites ignorées ; 129 tests passés, 38 ignorés**.
- `dart analyze` sur les fichiers Flutter concernés et `lib/main.dart` : code de sortie **0** ; deux infos de dépréciation de `package:flutter/material.dart` provenant de Flutter 3.50.2.
- Formatage Dart des fichiers touchés : effectué.
- `git diff --check` : passe après la mise à jour du compte rendu.

## Vérifications et points restants

- Les tests et analyses ont été exécutés localement. Aucun contrôle navigateur GitHub, Firebase, Render ou Africa’s Talking n’était requis pour ce changement.
- Hive persiste actuellement les données sans chiffrement configuré pour cette boîte ; l’ajout d’un chiffrement local dédié reste à décider.
- La synchronisation automatique fonctionne pendant que l’application est active et au démarrage suivant ; un service natif d’arrière-plan n’est pas implémenté.
- Le journal serveur reste la source de vérité. L’élément `synced` est conservé localement pour traçabilité ; aucun mécanisme de purge n’est défini.
- Les conflits ne modifient pas silencieusement l’écriture originale : le parcours propose une écriture corrigée avec une nouvelle clé. Les besoins de correction de catégorie/caisse ou d’annulation comptable restent à préciser.
- La validation utilisateur a été reçue. Le commit code `03a097a` est créé ; le commit documentaire et la publication sont réalisés dans la passe de finalisation WO-03.
