# Proposition d’architecture — WO-06

**Statut :** proposition à arbitrer avant tout code.
**Branche :** codex/wo-06-stock-assets-payables-receivables-proposal
**Base synchronisée :** origin/main à b9b12fe.
**Objectif AEJ :** stock, immobilisations, dettes et créances du pack PME, dossier AGR-C-76002-21.

## Faits vérifiés dans le dépôt

- WO-01 fournit businesses/{businessId} et members/{uid} ; business.policy.js définit les rôles owner, admin, manager, member, viewer, et business.service.js vérifie l’appartenance active.
- WO-02 expose /api/businesses/:businessId/cashboxes et /journal-entries via businesses.routes.js. Les appels passent par authenticateUser ; business-ledger.service.js demande ensuite une permission d’entreprise.
- La création d’une écriture valide un montant entier XOF, une caisse active et une clé Idempotency-Key. Dans une seule transaction Firestore, elle crée l’écriture, enregistre l’empreinte/réponse idempotente et met à jour le solde de caisse. Un rejeu identique ne cumule pas une seconde fois ; une clé incohérente ou détenue par un autre membre donne 409.
- journalEntries distingue seulement income, expense, transfer. Les transferts sont exclus des recettes/dépenses brutes. cashboxes porte des soldes/agrégats dénormalisés rapprochables.
- firestore.rules autorise la lecture des sous-collections members, cashboxes et journalEntries aux membres actifs et refuse les écritures client. Les nouvelles collections n’ont encore ni règle explicite ni index.
- Aucun sous-registre de stock, d’actifs, de tiers, de dettes ou de créances, aucun lettrage, et aucun grand livre comptable général n’a été trouvé dans les contrats WO-01/WO-02.

## Proposition recommandée

### 1. Sous-registres isolés par entreprise

Toutes les données métier résident sous businesses/{businessId}. Schéma conceptuel :

- inventoryItems/{itemId} : nom, SKU facultatif unique par entreprise, unité de base, précision de quantité approuvée, état actif/archivé et méthode de coût.
- stockMovements/{movementId} : article, type receipt | issue | adjustment | reversal, delta signé, coût unitaire XOF le cas échéant, date effective, auteur, référence source, clé idempotente et référence de contre-écriture. L’historique est immuable ; onHandQuantity peut être un cache reconstruit des mouvements, jamais la seule source de vérité.
- assets/{assetId} : description, catégorie, date et coût d’acquisition, durée utile, valeur résiduelle, méthode et date de mise en service, état. assetEvents/{eventId} conserve mise en service, amortissement confirmé, cession et contre-écriture ; valeur nette et amortissement cumulé sont reconstruits/reconciliables.
- counterparties/{counterpartyId} : type fournisseur/client, nom et seules coordonnées nécessaires. Éviter de stocker des données personnelles superflues.
- payables/{documentId} et receivables/{documentId} : référence de facture, tiers, dates d’émission/échéance, montant XOF original, montant ouvert, statut et références aux mouvements associés. settlements/{settlementId} conserve le paiement/encaissement, allocations aux documents, caisse, écriture de journal liée, auteur, date et Idempotency-Key.

Les totaux matérialisés (quantityOnHand, openAmount, netBookValue) sont des caches calculables ; les mouvements/événements immuables restent la piste d’audit et permettent le rapprochement.

### 2. Commandes API, pas de mutations Firestore Flutter

Routes proposées, à confirmer avant implémentation :

- GET/POST /inventory/items, PATCH /inventory/items/:itemId (métadonnées seulement).
- GET/POST /inventory/movements, GET /inventory/items/:itemId/summary ; la réception, sortie, correction et contre-écriture sont des commandes explicites.
- GET/POST /assets, GET/PATCH /assets/:assetId (champs de description seulement), POST /assets/:assetId/events.
- GET/POST /counterparties, PATCH /counterparties/:counterpartyId (archivage plutôt que suppression).
- GET/POST /payables et /receivables pour brouillons, POST /:documentId/post, GET /:documentId, POST /:documentId/settlements, POST /:documentId/reversals.

Tous les chemins exigent identité Firebase, businessId valide, appartenance active et permission spécifique. L’API contrôle que chaque itemId, cashboxId, counterpartyId et document lié appartient à la même entreprise.

### 3. Rôles proposés, à valider

- owner / admin : configuration, validation/posting, contre-écritures et accès complet.
- manager : opérations courantes, réception/issue et règlements ; contre-écritures soumises à approbation.
- member : saisie de brouillons et événements opérationnels explicitement permis ; pas d’édition/suppression d’événement validé.
- viewer : lecture seulement.

Le modèle actuel donne aux member la permission d’écrire au journal et laisse tout membre actif lire les caisses/journal via les règles. Si certaines dettes, valeurs d’actifs ou coordonnées de tiers doivent être confidentielles par rôle, leur lecture devra passer par une API autorisée par permission (ou par des règles Firestore au niveau de ces sous-collections), au lieu d’hériter aveuglément de la lecture WO-02.

### 4. Transition et audit

Documents transactionnels : draft → posted → partially_settled → settled ; overdue est un état calculé quand le solde reste dû après échéance. Brouillon annulable ; un document posté n’est ni modifiable ni supprimable : on le corrige par reversal lié à l’original, puis éventuellement par un nouveau document.

Mouvement : draft → posted → reversed (le statut reversed est déterminé par une contre-écriture liée). La transition posted valide l’article, la quantité disponible, la période/date, la caisse et le droit de rôle.

Chaque commande qui change un solde utilise une Idempotency-Key persistée avec empreinte, UID, opération, identifiant résultat et réponse. Rejeu même clé/payload = même résultat ; autre payload ou propriétaire = 409. L’API ne doit pas appeler createJournalEntry() puis écrire ensuite le document source en deux opérations : il faut une opération d’orchestration qui persiste source, mouvement, allocation/règlement, écriture journalEntries, agrégats de caisse et idempotence dans une seule transaction Firestore, ou qui rejette l’opération entière.

### 5. Rapprochements et risque de double comptage

- Quantité physique comptable = somme des mouvements postés/reversals par article ; tout cache doit s’y réconcilier.
- Solde payable/receivable = montant original moins allocations confirmées, augmenté des reversals appropriés ; la somme doit correspondre aux règlements liés.
- Solde de caisse doit rester openingBalance + income - expense + transfersIn - transfersOut, comme WO-02, et égaler les écritures de paiement/encaissement créées pour WO-06.
- Un document reconnu comme revenu/charge à sa validation ne doit pas redevenir un revenu/charge brut à son règlement. Le contrat WO-02 income/expense ne distingue aujourd’hui pas achat de stock, acquisition d’actif, règlement d’une dette et charge d’exploitation.
- Pour la marge et le bilan de WO-07, la seule juxtaposition du journal de caisse et des soldes de sous-registres ne suffit pas toujours : achats de stock vs coût des ventes, amortissements, ventes à crédit et charges à payer dépendent d’une convention comptable. La proposition conserve la piste source et les liens, mais recommande de choisir avant WO-06 si un sous-grand-livre en partie double est nécessaire pour que WO-07 calcule des états fiables. Aucun chiffre comptable ne doit être présenté comme un résultat conforme à un référentiel sans validation comptable.

## Options comptables à arbitrer

1. **Sous-registres opérationnels + base trésorerie.** Conserve WO-02 comme journal monétaire et suit séparément stock/actifs/dettes/créances. Plus léger, mais ne produit pas de marge ou bilan complet conforme sans ajustements manuels de clôture.
2. **Partie double / écritures comptables liées aux événements (recommandée si WO-07 doit sortir un vrai compte de résultat et bilan).** Chaque facture, réception/acquisition, règlement, amortissement et reversal poste des lignes équilibrées, avec la jambe de trésorerie reliée une fois au cash journal. Plus fiable et auditable, mais nécessite plan de comptes, règles de posting, migrations et revue par un expert-comptable.

## Questions de décision avant GO

1. **Base comptable :** trésorerie ou engagement ? Pour le stock, l’achat devient-il charge à l’achat ou coût des ventes à la sortie ? Une vente à crédit devient-elle un revenu à l’émission de la facture ou à l’encaissement ?
2. **Valorisation stock :** inventaire quantitatif sans valeur, coût moyen pondéré ou FIFO ? Quelles unités et combien de décimales de quantité ? Les ajustements négatifs sont-ils permis après approbation ?
3. **Immobilisations :** seuil d’immobilisation, amortissement linéaire/dégressif, durée, valeur résiduelle, date de départ (achat ou mise en service), traitement de la cession.
4. **Approbations et rôles :** quels rôles peuvent poster facture, ajuster stock, modifier coût, payer et contre-passer ? Un seuil de double approbation est-il requis ?
5. **Documents et tiers :** numéros de facture uniques par entreprise/type ? Faut-il joindre une photo/PDF du justificatif et avec quelle politique de rétention ? Quelles coordonnées sont indispensables ?
6. **Périodes :** autorise-t-on les dates rétroactives et corrections après clôture mensuelle ? Une clôture/validation des périodes est-elle requise dès WO-06 ou réservée à WO-07 ?
7. **Caisse et comptes :** la sélection d’une caisse et la création atomique de l’écriture WO-02 sont requises pour tout règlement ; confirme-t-on XOF seul en V1 ?

## Critères de revue avant implémentation

- Le responsable produit et le référent comptable répondent aux questions 1–4 au minimum.
- Le coordinateur valide l’option de modèle comptable, les permissions et les transitions ci-dessus.
- Dev 3 valide l’atomicité/idempotence et les règles Firestore ; Dev 5 confirme la stratégie d’émulateurs/tests.
- Après GO, détailler les collections/index et erreurs API exacts, puis implémenter backend/Firestore avant de connecter les vues Flutter. WO-07 reste non démarré et dépend de WO-05/WO-06 intégrés.
