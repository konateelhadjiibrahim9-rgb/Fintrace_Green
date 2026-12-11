# Proposition de cadrage — WO-05 Personnel et paie simplifiée PME

- **Statut :** proposition à relire — aucune implémentation
- **Branche :** `feat/wo-05-pme-payroll`
- **Base :** `main` synchronisée avec `origin/main`, commit `b9b12fe`
- **Responsable proposé :** Dev 1 — domaine finance
- **Dépendances :** WO-01 (membres et accès entreprise) et WO-02 (caisses et journal)
- **Décisions légales/fiscales appliquées :** aucune

## Objectif

Fournir aux PME un registre limité des collaborateurs, des périodes de paie et des fiches de paie, avec un lien contrôlable entre un décaissement confirmé et une dépense du journal PME. Le produit ne doit pas présenter cette fonctionnalité comme un calcul certifié de paie, un bulletin conforme ou un conseil juridique/comptable.

## Faits vérifiés dans le dépôt

- Le journal PME vit sous `businesses/{businessId}`. Ses routes sont montées sous `/api/businesses`; ses contrôleurs reçoivent l’UID vérifié et le `businessId`.
- Les rôles existants sont `owner`, `admin`, `manager`, `member` et `viewer`. Les capacités actuelles couvrent `read`, `cashbox:manage` et `journal:write`, mais aucune capacité paie n’existe.
- Le journal accepte des montants XOF entiers sûrs, positifs, une caisse source active et les catégories `income`, `expense` ou `transfer`. Une dépense met à jour le solde et les agrégats de caisse dans la même transaction Firestore.
- Une clé `Idempotency-Key` est requise. Le journal et son enregistrement d’idempotence sont créés atomiquement avec la mise à jour de caisse.
- `firestore.rules` autorise actuellement tout membre actif à lire l’entreprise, les caisses et les écritures du journal; les écritures directes clientes sont interdites. Les sous-collections employés/paie n’ont pas encore de règles dédiées.
- WO-07 demande des totaux déterministes, le fuseau d’Abidjan et que la paie soit comptée une fois; il réserve la définition comptable à valider par un expert-comptable.

## Proposition de périmètre de première livraison

### Inclus, sous réserve des décisions ci-dessous

- Registre entreprise de collaborateurs avec identifiant opaque, nom d’affichage, poste, statut et dates d’effet; ne collecter que les données nécessaires à l’usage confirmé.
- Gestion des périodes et fiches de paie avec historique des versions et événements d’audit (création, modification, validation, paiement et correction).
- Saisie explicite des éléments monétaires en XOF entiers. Tout total dérivé doit être reproductible à partir des éléments conservés et d’une version de calcul connue.
- Confirmation manuelle d’un décaissement associé à une caisse PME existante. WO-02 fournit des caisses manuelles; aucun connecteur opérateur ou paiement automatique n’est présumé.
- API sous le contexte entreprise existant, par exemple `/api/businesses/:businessId/employees` et `/api/businesses/:businessId/payroll-periods/...`. Les chemins précis restent à valider avec l’architecture et les conventions Express.
- Écrans Flutter de liste, fiche collaborateur, période, fiche de paie et états chargement/erreur/refus.
- Aucun écran d’accès courant à la paie dans le panneau admin. Un éventuel support exceptionnel doit être audité, limité au besoin et minimisé.

### Hors périmètre de cette proposition

- Calcul automatique de taux légaux, cotisations, retenues fiscales/sociales, heures supplémentaires, indemnités, congés ou règles de rupture.
- Affirmation de conformité à un bulletin légal, calcul de droits ou déclaration auprès d’un organisme.
- Intégration bancaire/Mobile Money, versement automatique, comptabilité en partie double ou gestion de dettes/organismes collecteurs.
- Décision sur la durée de conservation légale ou la base juridique de chaque donnée personnelle.

## Invariants financiers proposés

1. Chaque somme stockée porte une devise explicite; pour le journal actuel, la devise est `XOF` et les montants sont des entiers positifs sûrs.
2. La période de paie et la date effective de paiement sont deux notions séparées. Les bornes de période sont explicites et les rapports mensuels suivent le fuseau `Africa/Abidjan` prévu par WO-07.
3. Créer ou valider une fiche ne modifie pas une caisse. Seul un décaissement confirmé produit un mouvement de caisse.
4. Une écriture journal liée représente le montant réellement sorti de la caisse. La fiche peut conserver d’autres montants, mais il ne faut pas écrire simultanément brut et net comme deux dépenses de trésorerie.
5. Le paiement et sa référence de journal doivent être idempotents et atomiques. Une répétition identique retourne le résultat existant; la réutilisation d’une clé avec un autre contenu est refusée. Une correction après paiement conserve l’original et passe par un événement/une contre-écriture traçable.
6. WO-07 ne doit compter une paie qu’une fois. La méthode de rapprochement entre masse salariale, retenues et décaissement reste à valider par un expert-comptable avant de figer les champs de total.

## Autorisation et confidentialité — décision bloquante avant code

Le WO-05 demande des données RH privées, mais le journal et les soldes de caisse sont actuellement lisibles par tout membre actif. Un simple champ privé sur la fiche ne protégerait donc pas un montant ajouté au journal : le membre pourrait aussi lire l’écriture, les totaux ou le solde modifié.

Avant l’implémentation, le responsable produit doit choisir et documenter l’un des modèles suivants :

- les membres actifs sont autorisés à voir les montants de paie dans le journal PME; ou
- les montants de paie sont restreints à des capacités explicites (`payroll:read`, `payroll:manage`, éventuellement `payroll:approve`) et le modèle de lecture des écritures, résumés et soldes de caisse est adapté pour éviter l’exposition directe ou par agrégat.

Dans les deux cas, le backend doit vérifier l’appartenance active et la capacité pour chaque route. Les règles Firestore doivent empêcher la lecture directe non autorisée des fiches, contrats et détails de paie; masquer les champs seulement dans Flutter ou l’API ne suffit pas si les règles exposent les documents. Les listes, journaux, erreurs et traces ne doivent pas contenir de noms, coordonnées, détails de contrat ou corps complet de fiche de paie sans nécessité démontrée.

## Décisions produit/comptables/juridiques à obtenir

1. **Cadence et validation :** périodes mensuelles seulement ou période libre; qui crée, valide et confirme un paiement; autoriser ou non les paiements partiels.
2. **Sens des montants :** définition métier du salaire de base, des primes, des retenues, du brut, du net payé et du coût employeur; règles d’arrondi/présentation.
3. **Traitement comptable :** confirmer si le journal actuel enregistre le décaissement net ou une charge salariale brute, et comment les retenues/liquidités dues sont représentées. Le journal WO-02 ne gère pas de compte de passif.
4. **Rôles :** décider quels rôles existants reçoivent les capacités paie. Ne pas déduire cette autorisation des capacités génériques `read` ou `journal:write`.
5. **Confidentialité :** décider si les membres peuvent voir les dépenses de paie, y compris via les soldes et totaux; définir les données collaborateur réellement nécessaires et la procédure de correction/suppression.
6. **Règles ivoiriennes :** toute automatisation d’une retenue, cotisation ou formule légale attend une source ivoirienne officielle vérifiée, sa date d’effet, l’interprétation retenue et une validation produit/juridique documentée. Aucune source ni aucun taux n’est présumé dans cette proposition.

## Critères d’acceptation proposés

- Un utilisateur d’une autre entreprise, un membre inactif ou un rôle sans capacité paie ne peut ni lire ni modifier les informations RH couvertes.
- Le modèle d’accès empêche également la fuite des montants par le journal, les résumés et les soldes de caisse, ou documente explicitement l’autorisation métier accordée aux membres.
- Les montants refusent fractions, négatifs, dépassement de précision et devise implicite.
- Une période ou un paiement rejoué ne crée pas de doublon; paiements, références et correction sont retraçables.
- Une seule écriture de trésorerie correspond à chaque décaissement confirmé; rapprochement de caisse et rapport WO-07 sont cohérents sur bornes de période et fuseau Abidjan.
- Les tests couvrent les rôles, l’isolation entreprise, les refus Firestore, les erreurs d’entrée, les doublons/rejeux, les montants limites, le lien dépense-paiement, la confidentialité indirecte et le comptage WO-07.
- Les tests et fixtures n’emploient que des personnes et montants synthétiques; aucun secret, document salarié réel ou contenu de fiche ne figure dans les logs.

## Plan de vérification après GO

- Tests unitaires backend du calcul/arithmetic versionné et validateurs XOF.
- Tests backend de capacité, appartenance entreprise, idempotence transactionnelle et références réciproques.
- Tests de règles Firestore avec émulateur pour accès autorisé/refusé aux collaborateurs, contrats et périodes de paie.
- Tests Flutter des modèles, formulaires, états d’erreur et affichage des données selon le rôle.
- Contrôle de réconciliation contre le journal WO-02 et de comptage unique dans les rapports WO-07.
- Aucun test juridique ou validation comptable ne sera revendiqué sans source et décision documentées.

## Revue demandée

Valider le périmètre de première livraison, le modèle d’accès au journal/soldes, la méthode comptable brut/net, la cadence et les rôles avant tout GO d’implémentation. Le statut du WO-05 reste inchangé jusqu’à cette revue.
