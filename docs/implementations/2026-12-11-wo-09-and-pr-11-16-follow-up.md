# Suivi post-fusion WO-09 et état des PR #11 / #16

Date du relevé : 11 décembre 2026.

## WO-09 — PR #22

- Fusionnée dans `main` par le merge commit `d77e2737dc459145dd8e9ff681d922acf81d0a1f`; tête fusionnée `c7ca44f928f3e598a9fabb1447d002da08eaf450`.
- Checks CI sur cette tête : Static Analysis & Tests, Flutter build, Build Debug APK et Security Scanning réussis. Build signé et déploiement ignorés pour une PR.
- Vérifications ciblées rapportées : 11 tests Flutter et 12 tests backend réussis; `git diff --check` propre. L’analyse Flutter locale a émis deux infos de dépréciation sur les imports Material préexistants et a retourné le code 1 uniquement à cause de ces infos.
- WO-09 est terminé et gelé après fusion.

## WO-11 — PR #16 (tri local des comptes)

- État GitHub le plus récent confirmé dans les échanges antérieurs : PR ouverte en brouillon; branche `codex/wo-11-account-sorting-proposal`, commit `544c928`. Quatre checks étaient alors passés et deux jobs étaient ignorés; les dernières vérifications du développeur n’ont pas permis de confirmer l’état terminal via GitHub.
- Après `git fetch origin --prune`, la branche locale est fondée sur `b9b12fe`; comparaison actuelle à `origin/main` : 10 commits derrière, 4 commits propres. Aucun rebase ni commit n’a été effectué.
- Action : Dev 4 doit actualiser la branche depuis `origin/main`, relancer les checks requis et demander la revue finale. WO-11 n’est pas considéré terminé.

## PR #11 (budgets et épargne; chantier distinct de WO-11)

- L’API GitHub n’a pas permis de revalider son état actuel. Dernier état connu : branche `codex/budgets-savings-ui-and-test-fixes`, tête `de70362`, PR ouverte en brouillon.
- Relevé local des refs après synchronisation : merge-base `3c95b870`; la branche a 19 commits derrière et 8 commits propres par rapport à `origin/main`, et son historique contient aussi des commits API/admin/IA associés à la PR #10. La base effective de la PR doit être confirmée avant revue finale.
- Point d’arbitrage comptable toujours ouvert : les budgets sont saisis en FCFA alors que les montants de transactions unifiées sont additionnés sans devise; les cartes détaillées peuvent ensuite afficher une devise convertie. Il faut décider si les budgets sont limités au XOF ou définir la règle de conversion avant validation des progressions multidevises.
- Action : ne pas fusionner avant l’arbitrage produit/comptable et la clarification de la base/périmètre de la PR. Aucun changement ni commit n’a été fait sur cette branche.

## État du dépôt

- `main` local est synchronisé avec `origin/main` sur `d77e273`.
- Le checkout principal `feat/wo-04-ai-receipt-scan` conserve ses changements locaux préexistants; ils n’ont pas été touchés.
