# Proposition WO-11 — Tri local de l’écran Comptes

**Statut :** proposition à approuver — aucune implémentation autorisée avant le GO explicite du coordinateur  
**Branche de cadrage :** `codex/wo-11-account-sorting-proposal`  
**Périmètre proposé :** tri d’affichage uniquement dans l’écran des comptes bancaires de l’utilisateur connecté.

## Constat vérifié

`AccountsScreen` lit `accountsProvider(user.uid)`. Ce provider utilise `AccountRepository.streamAccountsByUserId`, qui écoute `users/{uid}/accounts` dans Firestore et ordonne déjà les résultats avec les comptes par défaut en premier, puis `createdAt` décroissant. Le modèle `AccountModel` expose notamment `name`, `type`, `isDefault`, `createdAt`, `currentBalance` et `currency`.

Le menu de l’écran affiche actuellement « Trier », mais cette option ne fait qu’indiquer que la fonctionnalité sera disponible ultérieurement. L’API backend de lecture des comptes est réservée aux administrateurs et n’est pas la source de l’écran utilisateur. Le tri proposé ne doit donc appeler aucune route backend.

## Comportement proposé

- Garder le stream Firestore bancaire actuel comme source; aucun compte Mobile Money n’est ajouté.
- Trier une copie de la liste en mémoire pour l’affichage seulement. Ne pas modifier le résultat du provider, les soldes, ni l’ordre des écritures financières.
- Conserver « Ordre par défaut » comme valeur initiale : comptes marqués par défaut en premier, puis les plus récemment créés. Cette option réutilise l’ordre déjà produit par le repository.
- Proposer les critères suivants, avec direction visible dans le libellé :
  - Nom : A → Z / Z → A.
  - Type : A → Z / Z → A.
- Conserver le choix dans l’état local de l’écran; il revient à l’ordre par défaut quand l’écran est recréé. Une persistance entre sessions n’est pas incluse.
- Ne pas proposer un tri par solde dans cette première version : une comparaison brute entre montants en XOF, EUR ou USD ne représente pas une comparaison financière cohérente.

## Valeurs absentes et stabilité

- `AccountModel.fromJson` remplace les noms absents par `''` et les types absents par `CHECKING`; utiliser ces valeurs normalisées, sans introduire de lecture de champs Firestore supplémentaires.
- Normaliser les chaînes pour la comparaison (espaces de début/fin et casse), puis utiliser l’identifiant stable du compte comme départage. Le départage par identifiant reste dans le même sens croissant, quelle que soit la direction choisie, afin que des valeurs identiques gardent un ordre déterministe.
- L’ordre par défaut reste celui du stream existant. Le périmètre ne change pas le parseur de dates ni le comportement du repository.

## UI et accessibilité

- Remplacer le placeholder « Trier » par un menu de choix explicites, groupé sous un intitulé « Trier par ».
- Nommer chaque choix avec son champ et son sens; indiquer le choix actif avec un état sélectionné annoncé par les technologies d’assistance, pas seulement par la couleur ou une icône.
- Donner au bouton une infobulle/libellé accessible, conserver une zone d’activation adaptée et vérifier le rendu avec le texte agrandi.
- Garder les contrôles et le parcours dans les composants Material existants, et respecter les conventions de formatage et d’analyse Dart du dépôt.

## Fichiers envisagés

- `lib/presentation/screens/accounts/accounts_screen.dart` : état local du critère, menu accessible, copie triée utilisée pour les cartes.
- `test/screens/accounts_screen_test.dart` (ou emplacement de test déjà établi) : tests widget de l’ordre initial, du changement de critère/sens, des valeurs identiques/absentes et de l’absence d’effet sur le solde total.

Aucune modification n’est proposée à `account_provider.dart`, `account_repository.dart`, au modèle, aux routes ou services backend, ni aux règles Firestore. La fiche WO-11 n’est pas ajoutée à ce stade : ce document sert de cadrage à faire approuver avant la mise en œuvre.

## Risques et limites

- L’ordre par défaut dépend du tri déjà effectué par le repository; un changement de ce tri hors WO-11 pourrait changer le comportement de référence.
- Le tri par type utilise les valeurs métier actuellement stockées (par exemple `CHECKING`, `SAVINGS`, `INVESTMENT`); les libellés traduits de l’interface ne sont pas encore des champs de tri.
- Le tri par solde est exclu tant qu’aucune règle de conversion monétaire et de devise de référence n’est décidée.
- La source reste un stream Firestore direct. Les permissions continuent donc d’être appliquées par les règles Firestore et le chemin du compte de l’utilisateur authentifié; aucune route admin ne doit être branchée à l’écran.

## Vérifications prévues après approbation

1. Tests widget ciblés : ordre initial conservé; tri nom/type dans les deux sens; valeurs normalisées égales départagées par ID; total de solde identique avant/après tri.
2. `dart format --set-exit-if-changed` sur les fichiers Flutter modifiés.
3. `flutter analyze --no-fatal-infos`.
4. `flutter test <fichier_de_test_ciblé>` puis tests Flutter plus larges selon les contrôles CI requis et le périmètre final.
5. Revue manuelle de l’accessibilité du menu et du comportement avec texte agrandi.

Ces contrôles sont prévus seulement après approbation; aucun test ni changement fonctionnel n’est effectué dans cette étape de cadrage.
