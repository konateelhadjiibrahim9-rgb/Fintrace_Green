# WO-10 — Suivi fonctionnel

## Intégration

PR [#30](https://github.com/konateelhadjiibrahim9-rgb/Fintrace_Green/pull/30) fusionnée dans `main` le 2026-12-22. Head `e16b0d179eb33160de06223cd591fa82374ca777`; commit de fusion `b806ca1fc19c4fb407066294031978d759b5718c`.

## Livraison proposée

Comparaison de démonstration affichée dans l’écran d’abonnement. Le mensuel de 2 500 XOF annualisé sur 12 mois donne 30 000 XOF. Le tarif annuel fictif est de 25 000 XOF, soit une différence de 5 000 XOF. L’encart précise que les valeurs ne sont pas approuvées et ne lance aucun achat. Le Pack PME est exclu de l’encart pendant les arbitrages de bénéficiaire, sièges et périmètre.

La logique backend de comparaison refuse les offres indisponibles ou incompatibles. La tranche Flutter affiche les montants sans se connecter au flux de commande.

## Vérifications

`node --test backend/src/domain/offerComparison.test.cjs` réussi (2 tests). Les deux modules concernés passent `node --check`.

Sur la première exécution distante, le contrôle de formatage a échoué car `dart format` reformatait `demo_offer_comparison_card.dart`. Les deux getters sont maintenant au format attendu. Le contrôle local `dart format --output=none --set-exit-if-changed` rapporte 0 fichier modifié. Il affiche un avertissement de résolution de `flutter_lints` car ce worktree ne contient pas la configuration de paquets Flutter générée.

Le test widget échouait parce que `find.textContaining('5 000 XOF')` trouvait à la fois la ligne annuelle `25 000 XOF` et la ligne de différence. L’assertion vérifie maintenant le texte exact de chaque ligne.

Le workflow Flutter initial avait rapporté 127 tests passés et 1 échoué, ce test widget. Après correction, `C:\src\flutter\bin\flutter.bat test --no-pub test/demo_offer_comparison_card_test.dart` est resté sans sortie pendant 30 secondes et a été interrompu. Le test Flutter local n’est donc pas marqué réussi.

Après le correctif au commit `8333aaa`, les résultats distants sont passés : `Static Analysis & Tests` (analyse, formatage, suite Flutter), `Security Scanning`, `Build Debug APK` (8 min 35 s) et le workflow `build` (tests et build APK/web). Les étapes de build release signé et de déploiement Play ont été ignorées.

`git diff --check` réussi.

## Suite

Prix, fiscalité, période de facturation, renouvellement, annulation, remboursements, périmètre PME et autorisation de la navigation de paiement depuis les cartes préexistantes restent soumis à arbitrage produit/finance/juridique. L’affichage de démonstration ne valide aucun de ces choix.
