# WO-26 — Revue de parité auth admin

Les deux routeurs convergent actuellement sur les mêmes fonctions middleware : `adminRoutes.js` importe `authMiddleware` et `adminMiddleware`, qui sont des alias de `authenticateUser` et `requireAdmin` exportés par `auth.js`. Le routeur récent importe directement ces fonctions et ajoute `requireSuperAdmin` aux opérations de gestion des administrateurs. Les alias ne constituent donc pas une implémentation d’authentification distincte.

`authenticateUser` vérifie l’identité par JWT legacy ou Firebase ID token puis relit le profil `users/{uid}` pour le rôle et l’état actif. Les erreurs Firebase sont transformées en 401. La vérification de révocation Firebase n’est pas demandée explicitement à `verifyIdToken`, donc ce code ne garantit pas la prise en compte immédiate d’une révocation côté Firebase. Le middleware ne prend pas le rôle du corps de requête.

`createAdmin` n’accepte maintenant que `admin`, `superadmin` et `super_admin`, et exige que `permissions` soit un tableau. La route reste protégée par `requireSuperAdmin`. `admin.controller.test.js` couvre uniquement rôles acceptés/refusés et permissions de mauvais type. Les tests middleware préexistants couvrent un utilisateur ordinaire, un administrateur inactif et un superadministrateur pour `requireAdmin`/`requireSuperAdmin`, mais ne comparent pas encore les deux routeurs.

Les tests comparatifs de token invalide/expiré et de parité entre chaînes restent à ajouter. Aucun appel Firebase réel n’est utilisé.
