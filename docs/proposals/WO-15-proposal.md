# Proposition WO-15 — Fiabilisation fonctionnelle des échéances et rapports de trésorerie PME

## Résultat de l’audit intégré

WO-06 et WO-07 sont intégrés à `main` par les PR #36 (`4cf5e28`) et #35 (`be4a861`). Cet audit porte sur les contrats fonctionnels, les montants, les reprises idempotentes, les erreurs et la couverture des tests. Il ne propose aucun changement de permissions, d’authentification ou de règles d’accès.

### Constats démontrés

1. **Format date différent entre création et lecture WO-06.** `serializeDocument` et `serializeSettlement` ne convertissent en ISO que les instances `Date` ([business-obligations.service.js](../../backend/src/services/business-obligations.service.js#L73), [ligne 89](../../backend/src/services/business-obligations.service.js#L89)). Firestore Admin renvoie les champs persistés comme `Timestamp`; la réponse GET ne suit donc pas explicitement la forme ISO renvoyée par création. Définir et tester un sérialiseur unique pour `Timestamp`, `Date` et valeur absente.

2. **Chargement WO-06 sans pagination.** La liste lit toute la collection d’échéances en un seul `get()` ([business-obligations.service.js](../../backend/src/services/business-obligations.service.js#L150)). La réponse matérielle et son agrégat augmentent avec tout l’historique, y compris les documents réglés. Le contrat ne définit ni pagination, ni taille maximale, ni comportement si un écran ne reçoit qu’une page.

3. **Rapport WO-07 sans rapprochement persistant.** Le prototype sait fournir un rapprochement via `closingByDate` ([wo07.js](../../backend/src/prototypes/wo07.js#L88)), mais le service ne renseigne pas cette donnée ([business-ledger.service.js](../../backend/src/services/business-ledger.service.js#L308)). Les réponses de l’API ont donc un rapprochement `unavailable`, même lorsque des `currentBalance` existent. Elles ne permettent pas de comparer les clôtures calculées à un solde enregistré.

4. **Chargement WO-07 non borné et lectures sans snapshot métier commun.** Le service charge tous les comptes de caisse et toutes les écritures dans deux requêtes distinctes ([business-ledger.service.js](../../backend/src/services/business-ledger.service.js#L319)). Il n’y a pas de pagination ni de limite de volume. Les deux lectures peuvent aussi observer des instants différents, sans identifiant de snapshot ou règle de complétude persistée.

5. **Erreurs de données incohérentes non normalisées.** Les validateurs de domaine lancent des `Error` ordinaires. Si un document Firestore est invalide, l’error handler le transforme en erreur interne générique au lieu d’un résultat de données invalides explicite. Le contrat entre corruption de source, période incomplète et erreur interne n’est pas défini.

6. **Idempotence métier insuffisamment spécifiée par les tests.** Les tests WO-06 vérifient le rejeu à payload identique et le dépassement du solde, mais pas la réutilisation d’une clé avec un payload différent, les deux règlements partiels successifs jusqu’au solde nul, ni les frontières de montants sûrs. Les tests WO-07 utilisent un faux Firestore qui renvoie toute la collection; ils ne couvrent pas le comportement paginé, une source modifiée entre lectures, ou l’écart entre solde courant enregistré et clôture d’une période passée.

## Objectif proposé

Stabiliser les contrats de lecture et de calcul des échéances PME et de comparaison de trésorerie en ajoutant une pagination explicite, une représentation date/erreur déterministe, et une définition vérifiable de la complétude et du rapprochement.

## Périmètre proposé

- WO-06 : normalisation des dates Firestore; pagination des listes et des règlements; maintien de l’agrégat avec pagination ou endpoint de synthèse clairement défini; règles d’erreur pour enregistrements persistés invalides; tests d’idempotence et de plusieurs règlements.
- WO-07 : lecture paginée complète sans rapport partiel silencieux; métadonnées de couverture et d’instant de lecture; définition du rapprochement réalisable à partir des sources actuelles; signalement précis des cas non rapprochables.
- Contrats d’API et documentation des réponses, pagination, dates, erreurs, montants et états de couverture.
- Tests unitaires Node sur tailles de page, page terminale, jeu de données au-delà d’une page, données invalides et dépassements de montants.
- Tests d’intégration Firestore Emulator sur les requêtes paginées et les types `Timestamp`, avec données entièrement fictives.

## Hors périmètre

- Aucune modification d’authentification, de permission, de règle d’accès ou de sécurité.
- Aucun nouveau traitement comptable ou lien automatique entre règlement et journal.
- Aucun compte de contrepartie, calcul de résultat, bilan, fiscalité, change ou correction rétroactive.
- Aucun écran Flutter, tant que son contrat de pagination et d’état incomplet n’est pas approuvé.

## Choix d’implémentation retenus

1. Paramètres `page`/`limit` avec défauts 1/50 et plafond 100; l’ancienneté est étiquetée comme agrégat de la page.
2. WO-07 utilise une transaction Firestore read-only commune pour les caisses et le journal, pages internes de 500, plafond explicite de 10 000 documents par source.
3. Le rapprochement compare `currentBalance` uniquement quand la fin de période correspond exactement au lendemain du jour courant; aucun rapprochement historique n’est inféré.
4. Une donnée persistée incohérente retourne HTTP 422 et un code métier dédié; un dépassement de lecture complète retourne `CASHFLOW_SOURCE_TOO_LARGE` en 422, jamais un sous-ensemble marqué complet.

## Critères d’acceptation proposés

- Un même document renvoie des dates ISO identiques après création, GET et rejeu idempotent, avec une date d’échéance `null` préservée.
- Deux paiements partiels successifs diminuent le solde exactement, le dernier peut le solder, et une clé réutilisée avec un autre montant ou une autre date est refusée sans second règlement.
- Les montants XOF acceptés restent des entiers sûrs; zéro, négatif, fractionnaire et valeur hors plage produisent le code d’erreur documenté.
- Une liste peut traverser plusieurs pages sans doublon ni omission dans un jeu stable; le contrat indique si le total et l’agrégat portent sur toutes les pages ou sur la page courante.
- Un rapport dépassant une page charge toutes les écritures couvertes ou retourne `complete: false`; aucun sous-ensemble ne peut être présenté comme complet.
- Un rapprochement `balanced` n’est possible que lorsqu’une source de clôture compatible avec la période est effectivement disponible. Une balance courante ne doit pas être utilisée comme clôture historique.
- Chaque erreur de donnée persistée est distinguable d’une période incomplète et d’une panne interne, sans exposer de document brut dans la réponse.
- Les tests passent avec les fausses données unitaires et Firebase Emulator; les commandes et résultats sont rapportés exactement.

## Fichiers probables

- `backend/src/services/business-obligations.service.js`
- `backend/src/services/business-ledger.service.js`
- `backend/src/domain/businessAging.js`
- `backend/src/domain/cashComparison.js` et `backend/src/prototypes/wo07.js`
- Tests de service/domain et `backend/tests/business-firestore-rules.test.js`
- `docs/work-orders/WO-06.md`, `docs/work-orders/WO-07.md` et leurs comptes rendus

## Vérifications de l’audit

- `node --test backend/src/domain/businessAging.test.cjs backend/src/services/business-obligations.service.test.cjs` — 6 passés.
- `node --test backend/src/prototypes/wo07.test.cjs backend/src/domain/cashComparison.test.cjs backend/src/services/business-ledger-cash-comparison.test.cjs` — 10 passés.
- Aucun fichier fonctionnel n’a été modifié pendant l’audit. Les tests d’émulateur et de route HTTP réelle n’ont pas été exécutés dans cet audit.

**Statut : proposition pour revue.** Ce document ne constitue pas un GO d’implémentation.
