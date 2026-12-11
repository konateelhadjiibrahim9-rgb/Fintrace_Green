# Proposition de cadrage — WO-10 Abonnements et facturation

Les recommandations ci-dessous sont des options de cadrage conditionnelles, pas des décisions produit, un choix de fournisseur, une autorisation d’intégrer ou un engagement de livraison/calendrier. Toute mise en œuvre reste suspendue aux arbitrages bloquants et à un GO explicite.

## Résultat de l’analyse

Cette proposition ne met en œuvre aucun paiement. Le dépôt contient des fondations d’abonnement et de paiement, mais pas de parcours d’encaissement prêt à activer : les méthodes publiques Mobile Money et CinetPay sont marquées `PREPARED` et désactivées; les autres méthodes sont indisponibles; `createPaymentIntent` rejette les méthodes désactivées avant toute écriture; aucune route webhook n’est enregistrée dans `backend/src/index.js` ou les routes montées. Les intitulés Orange Money dans les écrans/configurations et les données de migration ne prouvent pas un connecteur ou un compte marchand opérationnel.

Les abonnements sont aujourd’hui surtout administrés côté serveur. `GET /subscriptions/me` et `POST /subscriptions/me/cancel` sont authentifiés; les routes admin suivent un middleware `authenticateUser, requireAdmin`, et l’octroi Premium exige `requireSuperAdmin`. Le service crée un abonnement lié à un `userId`, écrit aussi le niveau sur le profil utilisateur et journalise l’octroi admin. Il ne modélise pas de bénéficiaire `businessId`, de cycle facturé, de reçu, de tentative de règlement ni de webhook. La révocation admin et l’annulation utilisateur modifient directement l’état.

Les règles Firestore autorisent une lecture propriétaire des abonnements et du ledger `payment_transactions`, mais interdisent aux clients toute écriture sur ces collections. Les méthodes de paiement sont elles aussi en lecture propriétaire et écriture serveur. Des index de requête existent pour les abonnements et le ledger canonique. Les écritures via Firebase Admin échappent aux règles Firestore : les contrôles d’identité, de rôle et d’appartenance devront donc être imposés et testés par l’API.

## Proposition de périmètre pour l’implémentation après GO

1. Définir un catalogue serveur versionné avec identifiants stables, prix entiers en unité mineure, devise explicite, périodicité, droits et date d’effet. Le client affiche ce catalogue; il ne décide jamais du prix, du statut payé ou des droits.
2. Implémenter une première intégration fournisseur unique après choix produit/technique : création d’une tentative côté serveur, référence interne opaque, retour client informatif et confirmation uniquement via une preuve fournisseur vérifiée côté serveur. Ne pas traiter une redirection client comme preuve de paiement.
3. Traiter les callbacks avec vérification de signature selon la spécification du fournisseur, protection contre rejeu, idempotence transactionnelle et association à une tentative existante. Enregistrer les événements financiers de façon append-only; ne jamais écraser une preuve antérieure.
4. Appliquer une machine d’état explicite couvrant attente, succès, échec, expiration, remboursement et contestation si le fournisseur les expose. Accorder ou retirer les droits uniquement après transition serveur admissible; réconcilier les états fournisseur et internes.
5. Première tranche limitée aux comptes individuels si les décisions produit le confirment. Reporter le Pack PME, les sièges, le bénéficiaire entreprise, les renouvellements automatiques, les remboursements automatisés et les octrois manuels de support à des décisions/tranches explicites. Ne pas prétendre livrer la facturation récurrente sans contrat fournisseur et politique définis.
6. Garder les routes `subscriptions/me` basées sur l’identité authentifiée; garder les routes admin derrière `requireAdmin`/`requireSuperAdmin`. Toute opération par entreprise devra dériver l’accès d’une adhésion active contrôlée côté serveur, jamais d’un `businessId` client non vérifié.

## Invariants montant, devise et sécurité

- Montants entiers en unité mineure, devise issue du catalogue et transaction immuable; ne pas utiliser des nombres flottants pour calculer le montant facturé.
- Comparer la devise et le montant confirmés avec le montant attendu enregistré avant de modifier l’abonnement. Rejeter les montants/devise inattendus, références inconnues et événements incohérents.
- Une seule transition de succès effective par tentative et par identifiant d’événement fournisseur; les doublons doivent retourner un résultat stable sans double activation ni double écriture comptable.
- Le serveur calcule l’échéance et le plan. Un payload client, un deep link ou un paramètre d’URL ne peut pas accorder d’entitlement.
- Vérifier signatures sur le corps brut selon le protocole documenté, limiter les callbacks, protéger les secrets dans le gestionnaire de secrets, et exclure des journaux ordinaires les signatures, numéros de téléphone, jetons et corps bruts. Les identifiants de corrélation doivent être opaques.
- Les règles Firestore gardent les écritures client interdites pour les abonnements et paiements. Ajouter/adapter les règles uniquement si un besoin de lecture est confirmé; contrôler les chemins imbriqués et l’accès inter-utilisateur/entreprise.

## Dépendances et risques à fermer avant implémentation

- Décisions produit listées ci-dessous, notamment qui est le bénéficiaire facturé et si le premier lancement inclut seulement l’achat ponctuel individuel.
- WO-01 (dépendance déclarée par le WO) et vérification que le catalogue de plans/droits est compatible avec le modèle existant `tier`, `features`, `status`, dates et `user.subscription`.
- Fournisseur, environnement sandbox, documentation de signature et callbacks, devise de règlement, frais, remboursements, rapprochement, délai de règlement, disponibilité marchande et procédure de rotation des secrets. Aucune de ces capacités n’est prouvée par le dépôt.
- Décisions fiscales/juridiques pour le marché de lancement : entité facturante, traitement des taxes, facture/reçu, mentions de prix TTC/HT, conservation comptable, remboursement et annulation. À valider par les responsables compétents; cette proposition ne constitue pas un avis fiscal ou juridique.
- Contradiction de prix à résoudre : le WO annonce Premium à 2 500 F CFA/mois et 25 000/an, Pack PME à 10 000/mois, alors que des calculs/fixtures existants emploient 3 000/mois et 30 000/an. Les statistiques actuelles dérivent en outre du revenu estimé depuis un nombre d’abonnements Premium, et ne représentent pas des encaissements confirmés.
- Le modèle actuel est par `userId`; le Pack PME implique `businessId`, sièges, rôle acheteur/administrateur, membres couverts et départ/ajout de membres, encore absents du service d’abonnement inspecté.

## Critères d’acceptation et plan de tests proposé

Les cas doivent être exécutés localement avec émulateurs/faux fournisseur; les tests unitaires n’appellent jamais le fournisseur réel. Les tests d’intégration sandbox ne seront permis qu’après décision explicite et configuration sûre.

1. Catalogue : chaque offre a un prix attendu en entier, devise et période; le client ne peut ni imposer un montant/devise ni modifier les droits.
2. Autorisation : non authentifié refusé; utilisateur ne lit/modifie que son abonnement; un client ne peut s’octroyer Premium; toutes les routes admin restent protégées; utilisateur non membre ne lit ni ne consomme les droits d’une entreprise.
3. Création : montant issu du catalogue; tentative liée au bon propriétaire/plan; états d’erreur, abandon et expiration ne créent aucun droit.
4. Callback : signature valide et événement correspondant font évoluer l’état une seule fois; signature invalide, corps altéré, référence inconnue, montant/devise discordants, statut non final, événement ancien/réjoué sont rejetés ou neutralisés sans entitlement.
5. Idempotence/concurrence : même callback répété ou traité concurremment ne double pas le ledger, la période ou les droits; événements distincts hors ordre ne régressent pas l’état final.
6. Cycle de vie : échec, expiration, annulation à effet immédiat ou en fin de période, renouvellement et remboursement suivent la politique produit approuvée; les données comptables restent conservées et les droits suivent l’état effectif.
7. Registre et rapprochement : journal immuable, lien de corrélation sans secret, rapprochement des cas ambigus et signalement sans inventer de revenu encaissé.
8. Règles Firestore : tests `@firebase/rules-unit-testing` couvrent lecture propriétaire, refus inter-utilisateur, refus des écritures client sur abonnement et ledger, et accès entreprise selon le modèle effectivement approuvé.
9. Routes/contrat : tests Express documentent codes d’erreur, forme de réponse, callback public sans session mais authentifié cryptographiquement, et absence d’accès admin/utilisateur non prévu.

## Décisions produit requises (bloquantes)

Répondre à ces points avant de figer le périmètre d’implémentation; les options de périmètre et les critères de test ci-dessus devront être ajustés aux décisions retenues.

1. Confirmer le prix faisant autorité pour Premium mensuel/annuel et Pack PME, la devise exacte (`XOF`/F CFA ou autre), si les montants sont TTC/HT et la date d’effet. Corriger la contradiction 2 500/25 000 vs 3 000/30 000 dans une tranche autorisée.
2. Choisir le lancement : achat ponctuel uniquement, ou renouvellement automatique; individuel seulement ou Pack PME inclus. Pour le PME, préciser entreprise bénéficiaire, nombre de sièges, gestionnaire payeur, règles d’adhésion et prorata.
3. Choisir le fournisseur initial et confirmer que le compte marchand, le sandbox, les webhooks signés et les événements de remboursement sont disponibles. Le dépôt ne démontre actuellement aucun connecteur actif.
4. Définir annulation (immédiate ou fin de période), remboursement/chargeback, échec de renouvellement, période de grâce et comportement des droits à expiration.
5. Approuver la matrice de droits exacte pour Gratuit, Premium individuel et PME; le code courant expose un ensemble de fonctionnalités de grant admin mais aucun catalogue produit complet faisant autorité.
6. Définir reçu/facture, mentions client, taxes, responsable de rapprochement et conservation des événements, après validation Finance/Juridique.
7. Décider si le support/admin peut octroyer, prolonger ou rembourser un abonnement payant et quelle justification/audit/approbation à deux personnes sont requis. Le grant superadmin existant est une concession gratuite, pas une preuve de flux de paiement.

## Fichiers candidats (à confirmer après arbitrages)

- Backend : `backend/src/config/paymentConfig.js`, `backend/src/services/payment.service.js`, `backend/src/services/subscription.service.js`, contrôleurs/routes de paiement et d’abonnement, middleware callback, configuration d’injection Firebase et journaux.
- Données/sécurité : `firestore.rules`, `firestore.indexes.json`, nouveaux tests de règles, tests unitaires services, tests routes/webhooks et fixtures synthétiques.
- Flutter : `lib/data/config/payment_config.dart`, modèle/API/repository/provider d’abonnement et écrans `lib/presentation/screens/subscription/` / paiement; conserver le serveur comme source de vérité.
- Admin : seulement si les décisions retiennent consultation ou intervention support; audit et permissions côté serveur obligatoires.

## Limites de cette revue

Revue statique du dépôt synchronisé à `d6749c5`. Aucun test, build, appel réseau fournisseur, changement de code produit, vérification de compte marchand, vérification GitHub/Firebase ni validation fiscale/juridique n’a été effectué. Le fichier `docs/DEVELOPMENT_TEAM_NORMS.md` n’est pas présent dans l’arbre Git examiné.
