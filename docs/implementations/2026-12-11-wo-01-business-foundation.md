# Compte rendu — WO-01 Fondation entreprise et membres

- **Date :** 2026-12-11
- **Statut :** DONE
- **Branche d’implémentation :** `feat/prochaine-etape-fintrace`
- **Commits :** `8735b5e` API/règles backend ; `c69b178` intégration Flutter/admin.
- **PR :** [#12 — feat(wo-01): fondation entreprise, membres et contrôle d’accès PME](https://github.com/konateelhadjiibrahim9-rgb/Fintrace_Green/pull/12), créée vers `main` et laissée en brouillon pour revue.

## Contexte

La fondation multi-entreprise est le prérequis du pack PME AEJ. Elle établit l’identité de l’entreprise, ses membres et la sélection/onboarding avant d’ajouter les données opérationnelles.

## Résultat livré

- API de création/consultation des entreprises et endpoints d’administration.
- Modèle d’entreprise et d’appartenance, rôles et règles Firestore d’isolation.
- Parcours Flutter de création/sélection d’entreprise et vue admin de consultation.

## Modèle et décisions

- Document racine `businesses/{businessId}` ; appartenance `businesses/{businessId}/members/{uid}`.
- UID fourni par l’authentification Firebase, et non par une entrée utilisateur arbitraire.
- Les accès d’entreprise reposent sur appartenance et rôle ; les règles client limitent les lectures/écritures conformément au code livré.

## Fichiers créés/modifiés

Commit `8735b5e` :

- `backend/src/controllers/businesses.controller.js`
- `backend/src/index.js`
- `backend/src/routes/businesses.routes.js`
- `backend/src/services/business.policy.js`
- `backend/src/services/business.policy.test.js`
- `backend/src/services/business.service.js`
- `backend/src/services/business.service.test.js`
- `backend/tests/business-firestore-rules.test.js`
- `firestore.indexes.json`
- `firestore.rules`

Commit `c69b178` :

- `admin-panel/src/App.jsx`
- `admin-panel/src/components/Layout.jsx`
- `admin-panel/src/lib/api.js`
- `admin-panel/src/pages/BusinessesPage.jsx`
- `lib/data/models/business_model.dart`
- `lib/data/repositories/business_repository.dart`
- `lib/data/services/api_client.dart`
- `lib/presentation/providers/business_provider.dart`
- `lib/presentation/router/app_router.dart`
- `lib/presentation/screens/businesses/businesses_screen.dart`
- `lib/presentation/screens/home/home_screen.dart`
- `test/business_model_test.dart`

## Vérifications

- Les deux commits sont visibles dans la PR GitHub #12, comparaison `main...feat/prochaine-etape-fintrace`.
- Cette passe a ouvert la PR via le navigateur GitHub, renseigné le titre et la description, puis l’a laissée en brouillon.
- Contrôle navigateur du 2026-12-11 : les deux workflows de PR sont terminés avec succès. `FinTrace CI/CD Pipeline` (run `48684849318`) a réussi Static Analysis & Tests, Security Scanning, Build Debug APK et Build Release AAB ; le job Deploy to Google Play (Internal Track) a été ignoré comme prévu pour une PR. `Flutter CI/CD` (run `48684849252`) a réussi son job build.
- L’application de revue Codex a affiché un échec de revue et un commentaire indiquant que le quota de revue était atteint ; ce signal est distinct des workflows CI ci-dessus.
- Les résultats chiffrés des suites de tests WO-01 ne sont pas présents dans les éléments de session retrouvés pour ce compte rendu ; ils ne sont donc pas revendiqués ici.
- Console Firebase, Render et Africa’s Talking : aucune modification ni vérification externe effectuée pour WO-01 dans cette passe.

## Points restants

- La PR est ouverte et prête pour revue ; elle n’est pas fusionnée au dernier contrôle.
- Valider les rôles métiers et le parcours de transfert/invitation avant d’élargir aux caisses et au journal.
