# Proposition de cadrage WO-07 — Bilans mensuels et annuels

## État et objectif

Proposition sur `codex/wo-07-reporting-framing`, créée depuis `origin/main` à `9de3428`. Un prototype de trésorerie sur données fictives est disponible dans [le compte rendu](WO-07-prototype.md). Aucun calcul réglementaire ni aucune convention comptable ne sont approuvés par ce document. L’intégration et les états comptables attendent un GO distinct et les décisions du référent comptable.

La livraison proposée commence par un rapport de trésorerie mensuel et annuel avec rapprochement au journal WO-02. Une seconde tranche ajoute le compte de résultat et le bilan actif/passif uniquement lorsque les sources et conventions nécessaires sont disponibles et validées. La comparaison au mois précédent et à la période de l’année précédente sera présentée séparément après clarification de « N-1 ».

## Sources et limites constatées

| Source | Disponible dans le dépôt | Manque pour les états comptables |
| --- | --- | --- |
| WO-02 | Caisses XOF, solde d’ouverture, journal daté `income`, `expense`, `transfer`, agrégats et références de caisse | Le journal décrit des flux. Ses catégories ne déterminent pas à elles seules produits, charges, dettes ou capitaux propres. La lecture existante est bornée à 2 000 écritures par plage et peut refuser une plage trop grande. |
| WO-05 | Prototype Dart en mémoire, mois de paie, base et primes, brut, retenues saisies, net et date de paiement distincte | Aucun journal comptable persistant, coût employeur, dette de retenues ou règle de constatation validée. Le débit du net simulé ne vaut pas charge de paie. |
| WO-06 | Prototype en mémoire, variations de stock au coût moyen mobile, dotations linéaires mensuelles, factures et règlements partiels, contrôle des soldes | Les événements ne portent pas encore toutes les dates et références nécessaires aux périodes. Aucun sous-registre persistant ni lien effectif avec WO-02. Plan de comptes, réceptions à facturer, départ des dotations et corrections restent à valider. |
| Rapport existant | `backend/src/routes/reports.routes.js` et `reportGeneration.service.js` couvrent des rapports techniques et marketing | Ils ne fournissent pas le bilan comptable par entreprise demandé par WO-07. |

Ne pas transformer une absence de données en zéro. Distinguer une période complète sans événement d’une période dont les sources sont incomplètes. Les états devront signaler la couverture, les écarts et les données manquantes.

## Données et conventions à obtenir

- Identifiant d’entreprise, devise XOF, identifiant stable et date effective de chaque événement, date d’enregistrement, référence de la source et de ses éventuelles corrections. Préciser le fuseau `Africa/Abidjan` et les bornes des périodes. Proposition de lecture sur intervalle début inclus, début de période suivante exclu.
- Pour la trésorerie, soldes d’ouverture par caisse, entrées, sorties et transferts reliés aux deux caisses. Le solde à une date exige l’historique antérieur ou une ouverture rapprochée.
- Pour le résultat en engagement, produits et charges constatés par période, coût des ventes, dotations et rattachement de la paie. Décider la date de constatation, le traitement des retours, des factures non reçues et des charges à payer. Une allocation de règlement ne crée pas une seconde charge ou un second produit.
- Pour l’actif/passif à la date de clôture, quantité et valeur de stock, coût et amortissement cumulé des actifs, créances et dettes ouvertes, caisse, autres actifs et passifs, capitaux propres d’ouverture et mouvements de capitaux. Le bilan complet nécessite aussi les soldes antérieurs et les écritures d’ouverture équilibrées.
- Pour la paie, distinguer brut, retenues, net payé, dettes de retenues et éventuel coût employeur. Définir les événements de constatation et de règlement. Aucun taux social, fiscal ou seuil légal n’est présumé.
- Pour les comparatifs, confirmer si N-1 désigne le mois homologue ou le mois précédent. Proposer les deux libellés explicites et, pour l’annuel, l’exercice précédent à périmètre comparable. Une donnée absente reste indisponible.
- Définir l’exercice, les dates de clôture, les corrections rétroactives, les versions publiées, l’arrondi, la classification des coûts directs et le traitement des exercices incomplets. Confirmer si les états sont des indicateurs de gestion ou des états soumis à un référentiel précis.

## Livraison proposée

1. **Contrats de sources.** Définir avec WO-02/05/06 les événements persistés et leurs liens. Fixer les conventions de période et le plan de comptes minimal avec le référent. Documenter les données manquantes et les conditions permettant de déclarer une période complète.
2. **Trésorerie.** Calculer par caisse et par période les entrées, sorties et transferts séparés. Reconstituer ouverture et clôture depuis les événements. Montrer le détail des sources et le rapprochement au solde WO-02. Ne pas présenter la différence entrées moins sorties comme résultat net.
3. **Résultat et bilan.** Après validation des conventions et disponibilité des données, calculer produits, charges, coût des ventes, marge si les coûts directs sont classés, résultat et soldes de clôture. Rapprocher actif et passif avec les capitaux propres et le résultat selon la convention approuvée. Si les sources manquent, marquer l’état incomplet et expliquer les postes manquants.
4. **Périodes et versions.** Définir une génération reproductible sur un ensemble de sources identifié. Prévoir une version de calcul et une date de prise en compte. Décider si une clôture figée est requise et comment une correction crée une nouvelle version. Ne pas écraser un état déjà approuvé.
5. **Consultation.** Proposer les rapports mensuels et annuels sous `/api/businesses/:businessId/reports` avec période explicite, état de complétude, devise, références de rapprochement et détail des postes. Les routes et écrans restent à valider. Présenter les comparatifs avec leur période et leur disponibilité.
6. **Validation.** Vérifier les exemples, les périodes limites, les transferts, les paiements décalés, les données absentes et les corrections. Comparer les totaux aux sources et faire valider les conventions par le référent avant publication. L’intégration et les tests applicatifs attendent un GO distinct.

## Exemples fictifs

### Trésorerie et paie

En décembre, une caisse ouvre à 500 000 XOF. Une paie de décembre porte sur 300 000 de base et 30 000 de prime, soit 330 000 brut. Une retenue saisie de 20 000 donne un net de 310 000, payé le 3 janvier. Sans autre flux, la caisse de décembre reste à 500 000 et celle de janvier clôture à 190 000. Une seconde caisse reçoit ensuite un transfert de 40 000, la première clôture à 150 000 et la seconde augmente de 40 000. Au niveau consolidé, le transfert ne crée aucun produit ni charge.

Si le référent retient la constatation en décembre, le brut de 330 000 et les obligations correspondantes devront être comptabilisés selon le plan validé. En janvier, le paiement du net réduit la dette correspondante sans créer une seconde charge de 310 000. Le traitement des 20 000 de retenues et du coût employeur reste à décider. Un rejeu du paiement ne doit pas modifier les soldes.

### Résultat et bilan illustratifs

Hypothèse pédagogique d’engagement et de réception immédiatement rapprochée à sa facture. Au début du mois, caisse 100 000, actif immobilisé 120 000 sans amortissement antérieur, capitaux propres 220 000. Aucun autre solde d’ouverture.

- Achat à crédit de 20 unités pour 24 000, puis sortie de 5 unités au coût moyen de 1 200. Stock final 18 000 et coût des ventes 6 000.
- Facture de prestation 9 000, facture de charge 12 000, paiement fournisseur 5 000 et encaissement client 4 000. Caisse finale 99 000, créance 5 000, dette totale 31 000.
- Dotation mensuelle fictive 3 000. Valeur nette de l’actif 117 000. Résultat illustratif 9 000 − 6 000 − 12 000 − 3 000 = −12 000.
- Actif total 99 000 + 18 000 + 5 000 + 117 000 = 239 000. Passif et capitaux propres 31 000 + 220 000 − 12 000 = 239 000. Cet équilibre dépend des hypothèses et des ouvertures indiquées.

Si la caisse enregistrée vaut 99 100, l’écart avec les flux est +100. Si le stock enregistré vaut 17 999, l’écart est −1. Signaler ces écarts et leurs sources sans ajustement automatique.

## Critères de rapprochement et d’acceptation

- Pour chaque caisse, clôture = ouverture + entrées − sorties + transferts reçus − transferts émis. La somme consolidée des transferts est nulle. Les règlements liés sont comptés une seule fois.
- Le stock de clôture correspond aux mouvements valorisés. Les dettes et créances correspondent aux montants initiaux diminués des allocations confirmées. La valeur nette d’un actif correspond à son coût diminué des dotations cumulées selon les conventions validées.
- Le résultat exclut les transferts internes. Une paie ou une facture et son règlement ne sont pas additionnés comme deux charges. Une dotation ne génère aucun flux de caisse.
- Si un bilan complet est disponible, actif = passif + capitaux propres selon le modèle retenu. Un écart ou un poste sans source empêche de qualifier le bilan de rapproché.
- Les bornes de mois et d’année, les dates de paiement distinctes, les comparatifs sans données, les corrections et les rejeux sont couverts par des cas déterministes. Un rapport annuel se rapproche des périodes mensuelles à périmètre et version identiques.
- Une plage trop volumineuse ne produit pas un total partiel présenté comme complet. Prévoir lecture paginée ou agrégats rapprochés et contrôler la couverture de toutes les sources.

## Arbitrages avant GO

1. Produit et comptabilité choisissent la portée du premier rapport, la définition de N-1 et la distinction entre rapport de gestion et état réglementaire.
2. Le référent comptable valide base de constatation, plan de comptes, ouvertures et capitaux propres, classement des coûts directs, traitement de la paie et des retenues, valorisation et amortissements.
3. Produit et comptabilité fixent clôtures, corrections, versions, fuseau et règles d’arrondi. Les durées, seuils et taux éventuels restent à fournir par les responsables compétents.
4. Les responsables WO-02/05/06 confirment les sources persistantes, les liens et la stratégie de reprise. Les prototypes WO-05/06 ne suffisent pas à produire un bilan de production.

## Limites de la proposition

Revue statique des documents et des sources locales. Aucun calcul réglementaire, changement applicatif, test, commit ou push effectué pour WO-07.
