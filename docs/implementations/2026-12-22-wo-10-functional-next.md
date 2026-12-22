# WO-10 — Suivi fonctionnel

## Livraison proposée

Comparaison de démonstration affichée dans l’écran d’abonnement. Le mensuel de 2 500 XOF annualisé sur 12 mois donne 30 000 XOF. Le tarif annuel fictif est de 25 000 XOF, soit une différence de 5 000 XOF. L’encart précise que les valeurs ne sont pas approuvées et ne lance aucun achat. Le Pack PME est exclu de l’encart pendant les arbitrages de bénéficiaire, sièges et périmètre.

La logique backend de comparaison refuse les offres indisponibles ou incompatibles. La tranche Flutter affiche les montants sans se connecter au flux de commande.

## Vérifications

`node --test backend/src/domain/offerComparison.test.cjs` réussi (2 tests).

Le test Flutter ciblé `flutter test test/demo_offer_comparison_card_test.dart` et le formatage Dart restent à valider. Les commandes `dart format` puis `dart --version` n’ont rendu aucune sortie et sont restées bloquées environ 30 secondes, puis 10 secondes. Aucune conclusion de réussite Flutter n’est tirée.

`git diff --check` réussi.

## Suite

Prix, fiscalité, période de facturation, renouvellement, annulation, remboursements, périmètre PME et autorisation de la navigation de paiement depuis les cartes préexistantes restent soumis à arbitrage produit/finance/juridique. L’affichage de démonstration ne valide aucun de ces choix.
