# WO-25 — Analyse et proposition Flutter

## État

Analyse uniquement. Aucun code fonctionnel ni test exécuté. Branche `codex/wo-25-mobile-obligations-pagination`, créée depuis `main` au SHA `1e272a90113b7c525a30049520380d55fd48b6d5`.

## Constat du contrat

Le service `backend/src/services/business-obligations.service.js`, méthode `list`, valide le type, autorise `read`, applique `page`/`limit` (valeurs par défaut 1/50 et plafond 100), trie `createdAt` croissant, charge `limit + 1`, applique un offset et retourne `hasMore`. L’objet pagination inclut `agingScope: 'page'`. L’ancienneté est calculée uniquement sur les documents de cette page. Le contrôleur enveloppe les résultats sous `success/data`, et la route est `GET /api/businesses/:businessId/obligations/:kind`.

Les routes de détail paginent séparément `settlements`, mais cette tranche vise la liste des obligations et n’élargit pas le WO au détail des règlements.

## Constat Flutter

La recherche dans `lib/` n’a trouvé aucun modèle, repository, provider ou écran Flutter pour `payable`/`receivable`. L’API est donc actuellement consommée côté backend seulement. WO-06 documente les modèles, rôles et limites comptables, mais ne fournit pas d’écran mobile raccordé.

## Proposition

Créer un client typé et un état de pagination par entreprise/type. Garder la page courante explicite, réinitialiser à la page 1 lors d’un changement de contexte, exposer `hasMore` et indiquer visuellement que l’ancienneté concerne la page courante. Couvrir les transitions et erreurs avec des tests unitaires/provider/widget. La fiche WO-25 contient contrat, critères et risques détaillés.

## Vérifications

- Lecture statique des routes et service backend, du contrôleur, de `docs/work-orders/WO-06.md` et `docs/work-orders/WO-15.md`.
- `rg` sur les symboles obligation/payable/receivable dans `lib/`, `backend/src/` et la documentation.
- Aucun test ou analyse exécuté, car aucun code n’a été modifié.

## Risques relevés

La pagination backend par offset avec tri sur création peut déplacer des éléments si des documents sont insérés entre deux chargements. L’agrégat `aging` ne porte pas sur toutes les pages. L’interface ne doit donc ni le présenter comme total global ni additionner naïvement plusieurs pages. Les décisions d’écriture comptable restent hors périmètre.
