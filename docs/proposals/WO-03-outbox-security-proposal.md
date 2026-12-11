# Proposition WO-03 — Sécuriser et isoler l’outbox du journal PME

**Statut : PROPOSAL — aucun correctif fonctionnel avant le GO explicite du coordinateur.**
**Branche de proposition :** `codex/wo-03-outbox-proposal`, créée depuis `origin/main` synchronisée.
**Référence examinée :** branche `origin/feat/wo-03-offline-journal-sync` (commits `03a097a` à `1b7b96d`, associée à la PR #14 selon le suivi du coordinateur). La page GitHub de la PR n’était pas accessible depuis l’outil de consultation de cette session; l’analyse porte sur la branche distante locale en lecture seule.

## Constat

La PR #14 ajoute `BusinessJournalOutboxService` et `BusinessJournalOutboxItem`. L’outbox est une boîte Hive `business_journal_outbox_v1` contenant les commandes JSON en clair. Les objets portent `businessId`, une clé d’idempotence et l’état, mais pas l’UID Firebase auteur. `BusinessJournalSyncNotifier` initialise puis synchronise les éléments `pending` de toute la boîte sans vérifier l’UID courant. L’écran filtre les éléments affichés par `businessId`, ce qui ne cloisonne pas la file de synchronisation.

Le backend reçoit les appels avec une authentification Firebase et effectue l’autorisation `journal:write` pour l’UID authentifié. Le service de journal conserve déjà une clé d’idempotence stable et enregistre l’auteur côté serveur; les transferts sont traités dans la même transaction financière que leurs deux caisses. Le correctif mobile doit préserver ces garanties et ne jamais faire confiance à un UID fourni par le client pour autoriser une écriture.

## Recommandation

### 1. Chiffrement au repos

- Ouvrir les boîtes Hive de l’outbox avec `HiveAesCipher` et une clé AES-256 générée par un générateur cryptographiquement sûr.
- Conserver la clé dans `flutter_secure_storage`, protégée par le Keychain iOS / Android Keystore, et utiliser une clé distincte par UID. L’identifiant de boîte et le nom de clé stockés hors Hive ne doivent pas exposer directement l’UID; employer un identifiant dérivé non réversible ou une convention opaque versionnée.
- Versionner le format de l’outbox et de la clé. En cas d’indisponibilité du stockage sécurisé, de clé absente/corrompue ou d’échec de déchiffrement, échouer fermé : ne jamais ouvrir ou recréer silencieusement la boîte en clair.
- Ne journaliser ni clé, ni contenu d’écriture, ni dump JSON. Une rotation de clé doit ré-encrypter et vérifier les données avant de retirer l’ancienne clé.

### 2. Cloisonnement UID et cycle de session

- Ajouter `ownerUid` aux nouveaux éléments dès leur création, à partir de l’identité Firebase courante; ne pas accepter cet UID comme donnée d’autorisation libre saisie par l’appelant UI.
- Séparer stockage et accès par utilisateur (boîte/namespace opaque par UID et clé dédiée). L’état Riverpod expose uniquement les éléments du `ownerUid` actif.
- Avant toute synchronisation, relance ou correction, exiger que l’utilisateur Firebase actif soit connu et que l’élément appartienne à ce même UID. N’envoyer aucun élément sans UID, sans session ou d’un autre UID.
- Sur déconnexion ou changement d’UID : arrêter la planification des reprises, empêcher l’itération de commencer pour l’ancien UID, invalider l’état UI, fermer le contexte/boîte précédent et charger le namespace du nouvel UID seulement après authentification. Sérialiser les transitions et la synchronisation; revérifier l’UID avant chaque envoi. Une requête déjà partie ne peut être annulée de façon fiable : elle reste bornée par le jeton capturé et l’autorisation serveur de cet utilisateur.
- L’API continue d’utiliser l’UID du jeton Firebase pour vérifier l’accès actif à l’entreprise et `journal:write`. Si le client transmet un UID attendu comme garde contre une course de changement de session, le backend doit le comparer à `req.user.uid`; cette valeur ne devient jamais une source d’autorisation. Toute nouvelle dépendance backend doit rester petite et coordonnée avant implémentation.

### 3. Migration de l’outbox historique en clair

Les éléments actuels n’enregistrent pas leur auteur. L’UID historique ne peut donc pas être déduit de façon fiable du `businessId`, de la dernière session sauvegardée ou du compte actif. Attribuer automatiquement ces éléments à l’utilisateur connecté pourrait publier une écriture préparée par un autre membre.

- Au premier lancement de la nouvelle version, désactiver toute reprise automatique de `business_journal_outbox_v1` et placer les éléments sans auteur en quarantaine; ils ne sont ni affichés dans l’outbox d’un autre utilisateur, ni envoyés automatiquement, ni supprimés. La quarantaine est chiffrée avec une clé de migration conservée dans le stockage sécurisé de l’installation, séparée des clés UID; le provider utilisateur ordinaire ne liste que le nombre d’éléments à récupérer, jamais leurs données.
- Préserver les identifiants, dates, payloads, statuts et clés d’idempotence d’origine. Migrer/encoder vers un stockage chiffré, vérifier la relecture, puis marquer la migration achevée avant de retirer logiquement les anciennes entrées. La migration doit pouvoir reprendre après interruption sans dupliquer, perdre ou réaffecter implicitement une entrée.
- Proposer un parcours de récupération explicite : la personne choisit le compte à utiliser, voit les données avant confirmation et confirme l’attribution à ce compte. Revalider l’accès `journal:write` à l’entreprise en ligne avant de rendre l’élément synchronisable. Si la provenance ne peut être confirmée, garder en quarantaine ou permettre l’abandon explicite; aucune écriture n’est envoyée automatiquement.
- Pour une entrée récupérée, conserver sa clé et son identifiant si elle est renvoyée : un rejeu déjà accepté par le serveur sera reconnu, et une clé détenue par un autre auteur doit être refusée par le contrôle backend existant. Une correction comptable reste une nouvelle commande avec un nouvel identifiant et une nouvelle clé.
- La migration ne peut pas garantir l’effacement physique irréversible des anciennes pages Hive sur stockage flash. L’app doit supprimer/compacter l’ancienne boîte après vérification et documenter cette limite; aucune nouvelle donnée ne doit y être écrite.

## Idempotence, transferts et invariants financiers

- Conserver la même clé d’idempotence pour toutes les tentatives d’une même commande; ne pas la régénérer sur erreur réseau, redémarrage, changement réseau ou retour de session du même UID.
- Une correction d’un conflit représente une nouvelle écriture : nouvelle clé, tandis que l’original reste conservé avec son état de conflit.
- Un transfert conserve ses deux identifiants de caisse et suit le chemin transactionnel backend existant; il doit être créé entièrement ou pas du tout. Un rejeu avec la même clé ne doit pas débiter/créditer deux fois.
- Le client ne modifie ni solde ni devise pour contourner une validation serveur. L’authentification et la permission entreprise sont revérifiées côté serveur à chaque envoi.

## Fichiers pressentis après GO

- `lib/data/models/business_journal_outbox_item.dart` : champ `ownerUid`, version et compatibilité de désérialisation.
- `lib/data/services/business_journal_outbox_service.dart` : clé sécurisée, ouverture Hive chiffrée, namespaces UID, quarantaine et migration redémarrable.
- `lib/presentation/providers/business_ledger_provider.dart` : écoute auth, transition de compte, filtrage avant publication et garde de synchronisation.
- `lib/data/repositories/business_ledger_repository.dart` : vérification de l’identité attendue avant envoi; uniquement si le contrat de garde est retenu.
- `lib/presentation/screens/businesses/business_ledger_screen.dart` : états isolés de l’utilisateur et parcours explicite de récupération/abandon des entrées historiques.
- `backend/src/services/business-ledger.service.js` et contrôleur associé : seulement si une assertion UID attendu est ajoutée; l’autorisation reste fondée sur `req.user.uid` et les rôles actifs.
- `test/business_journal_outbox_test.dart`, tests provider/UI et tests backend autorisation/idempotence/transfert.

La proposition ne recommande aucune écriture Firestore directe, aucun changement de rôle d’entreprise et aucun nouvel endpoint métier. Pas de changement sur la PR #14 avant l’intégration de WO-13 sur `main`.

## Critères d’acceptation proposés

- Aucune nouvelle écriture PME n’est persistée en clair; l’outbox ne s’ouvre qu’avec la clé sécurisée attendue, sans fallback plaintext.
- Chaque nouvel élément est lié à l’UID Firebase authentifié à la création; la file, l’état UI, les relances et les envois sont limités à cet UID actif.
- À la déconnexion ou au changement d’UID, aucun nouvel élément de l’ancien UID ne démarre une reprise sous la session suivante; le backend continue de dériver l’auteur du token et de vérifier l’autorisation entreprise.
- Les anciennes écritures sans provenance fiable ne sont jamais synchronisées automatiquement. Elles restent chiffrées et isolées jusqu’à récupération explicitement confirmée et permission revalidée, ou abandon explicite.
- Une même commande réutilise son identifiant et sa clé à chaque retry; une correction crée une nouvelle commande et clé. Un transfert est atomique et son rejeu ne double aucun delta.
- Tests ciblés couvrent chiffrement/clé, séparation UID, changement de compte, migration/quarantaine, idempotence et transferts.

## Vérifications prévues après GO

1. **Chiffrement :** redémarrage avec même clé; impossibilité de lire le payload depuis les octets Hive; ouverture refusée avec mauvaise clé; perte/indisponibilité de `flutter_secure_storage` sans fallback en clair.
2. **Isolation :** deux UID distincts ne voient ni ne synchronisent les files de l’autre; changement A→B et déconnexion pendant attente; aucune reprise avec session absente; course pendant une synchronisation; récupération uniquement après retour de l’UID propriétaire.
3. **Migration :** anciennes entrées sans UID ne sont jamais envoyées automatiquement; récupération nécessite confirmation explicite et permission active; migration répétée/crashée conserve ID et clé; entrée illisible reste récupérable/quarantinée sans fuite de données.
4. **Idempotence :** erreur réseau et redémarrage réutilisent la même clé; correction crée une nouvelle clé; collision d’une clé appartenant à un autre UID est refusée.
5. **Transfert :** transfert réussit atomiquement; rejeu n’applique pas deux fois les deux deltas; refus/solde insuffisant ne laisse pas de demi-transfert.
6. `dart format`, `flutter analyze` et tests ciblés Flutter/backend, puis les contrôles CI requis. Aucun test n’est lancé pendant la phase de proposition.

## Décisions à confirmer à la revue

- Approbation du stockage Hive chiffré avec `flutter_secure_storage` et clés séparées par UID.
- Politique de récupération des entrées historiques sans provenance : confirmation utilisateur avec permission revalidée, ou quarantaine/abandon seulement.
- Besoin exact d’un champ de garde UID côté API; s’il est ajouté, il ne remplace jamais l’identité issue du token Firebase.
