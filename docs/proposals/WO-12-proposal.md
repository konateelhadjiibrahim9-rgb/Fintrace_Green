# Proposition WO-12 — Validation du tri de l’API admin Comptes

## Statut

Proposition de cadrage en attente d’approbation. Aucun changement fonctionnel n’est inclus.

## Constat vérifié

- `GET /api/accounts` et `GET /api/accounts/user/:userId` appellent `AccountService.getAllAccounts` dans `backend/src/routes/accounts.routes.js`.
- Les deux routes appliquent `authMiddleware` puis `requireAdmin`.
- `getAllAccounts` utilise actuellement `sortBy` comme propriété du compte sans allowlist.
- L’ordre est `asc` seulement si la valeur (insensible à la casse) est `asc`; toute autre valeur devient implicitement `desc`.
- Les conventions observées dans les services backend sont `page=1`, `limit=20`, page minimale 1 et limite bornée à 1–100. L’implémentation actuelle utilise `parseInt`, qui accepte des chaînes partielles et remplace des valeurs invalides par les défauts.
- Le résultat unifié dérive toujours `accountType`; `type` est fourni pour les comptes bancaires et fixé à `MOBILE_MONEY` pour Mobile Money. `currency` et `isDefault` sont définis dans les deux chemins de création, avec valeurs par défaut. `createdAt` et `updatedAt` sont écrits par les chemins de création examinés.
- `currentBalance`, `initialBalance`, `balance`, `accountNumber`, `phoneNumber`, `name`, `bankName`, `provider` et `lastSyncDate` sont des données financières, identifiantes, libres ou d’activité. Elles sont exclues du tri proposé, même si certaines sont renvoyées ou recopiées dans la réponse.
- La recherche des usages dans le dépôt n’a trouvé aucun client envoyant explicitement `sortBy`; le contrat d’intégrateurs externes reste inconnu.

## Contrat proposé

### Tri

Conserver `createdAt` par défaut et autoriser uniquement les métadonnées non sensibles présentes ou dérivées dans le format unifié :

`accountType`, `createdAt`, `currency`, `isDefault`, `type`, `updatedAt`.

Vérification champ par champ : `accountType` est synthétisé comme `bank` ou `mobileMoney`; `type` est enregistré ou normalisé pour Mobile Money; `currency` et `isDefault` sont définis pour les deux types; `createdAt` et `updatedAt` sont créés comme horodatages. Les champs de date sont comparés comme des dates. Les autres propriétés restent hors allowlist, dont les soldes, numéros de compte/téléphone, noms libres, banque/fournisseur, UID et clés arbitraires (`__proto__` inclus). Une clé non permise renvoie HTTP 400 (`INVALID_SORT_FIELD`).

### Ordre

Valeur par défaut `desc`; accepter `asc` et `desc` sans distinction de casse. Toute autre valeur fournie renvoie HTTP 400 (`INVALID_SORT_ORDER`) au lieu d’être convertie silencieusement en `desc`.

### Pagination

Si le paramètre est absent, conserver `page=1` et `limit=20`. S’il est fourni, exiger un entier sûr strictement supérieur ou égal à 1. Rejeter avec HTTP 400 (`INVALID_PAGINATION`) les zéros, négatifs, décimales, chaînes partielles, valeurs répétées/tableaux, valeurs non numériques et entiers hors capacité sûre. Toute valeur valide de `limit` supérieure à 100 reste plafonnée à 100.

Les clients qui omettent les paramètres ou envoient des entiers positifs gardent le contrat attendu. Les entrées invalides que `parseInt` corrigeait ou tronquait silencieusement deviennent des erreurs explicites; cette différence doit être signalée dans les notes de livraison.

## Compatibilité et sécurité

- Ne pas ajouter de route self-service de liste et ne pas ajouter de nouveau paramètre client `userId`.
- Garder les deux routes existantes derrière `authMiddleware` et `requireAdmin`; conserver la source `req.params.userId` sur la route ciblée.
- Ne pas modifier la forme de réponse `{ accounts, pagination }`, le filtre `type` ni les règles Firestore.
- La allowlist empêche le tri par clés arbitraires et exclut soldes, identifiants, coordonnées et propriétés libres.
- Confirmer l’authentification et l’autorisation avant tout appel au service dans les tests de route.

## Plan de tests après approbation

- Tests unitaires de `getAllAccounts` : champs permis en ascendant/descendant, dates Firestore/string/null, champs optionnels et égalités.
- Refus des clés non permises, dont `accountNumber`, `phoneNumber`, `__proto__` et une clé arbitraire.
- Défauts d’ordre, casse, et refus des ordres inconnus.
- Pagination par défaut si absent; refus de zéro, négatifs, décimales, chaîne partielle, valeur répétée, non numérique et entière hors capacité sûre; plafond de limite à 100.
- Tests HTTP des deux routes : anonyme et utilisateur non-admin refusés avant l’appel au service; admin autorisé.
- Fixtures synthétiques seulement; pas de Firebase réel ni de scénario staging.

## Fichiers envisagés

- `backend/src/services/account.service.js` — validation et allowlist.
- `backend/src/services/account.service.test.js` — tests unitaires des options et du tri.
- `backend/src/routes/accounts.routes.js` — documentation du contrat si nécessaire.
- Tests de routes admin, après inspection du harness HTTP existant.
- `docs/work-orders/WO-12.md` — fiche de périmètre et critères d’acceptation.

## Décision attendue

Approbation explicite du contrat avant toute modification fonctionnelle. La règle proposée rejette les valeurs fournies de `page` ou `limit` inférieures à 1 et plafonne `limit` à 100. Aucun test ne sera lancé avant demande.
