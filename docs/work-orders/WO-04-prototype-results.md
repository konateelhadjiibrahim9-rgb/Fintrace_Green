# WO-04 — Prototype Flutter du parcours de reçus

## Périmètre

Démonstration locale avec un reçu fictif. « Simuler une capture » et « Simuler un import » affichent le même exemple et indiquent la source choisie. Aucune caméra ou galerie réelle n’est ouverte. Aucun fichier n’est envoyé ou conservé. La confirmation affiche un résultat de simulation et ne crée aucune écriture.

Le brouillon permet de corriger le commerçant, la date, le montant et la catégorie, puis de choisir une caisse fictive. Le récapitulatif permet de revenir aux champs avant confirmation. Le montant doit être un entier positif en XOF. Le formulaire demande confirmation avant abandon.

## Livrables

- `lib/presentation/screens/businesses/receipt_flow_prototype.dart` contient le parcours.
- `lib/receipt_flow_demo.dart` fournit un point d’entrée de démonstration indépendant.
- `test/receipt_flow_prototype_test.dart` vérifie la correction, le refus d’un montant fractionnaire, la confirmation locale et l’abandon après import.

Lancement de la démonstration dans un environnement Flutter préparé avec `flutter run -t lib/receipt_flow_demo.dart`.

## Décisions restantes

- Confirmer les formats d’image, la taille maximale et les langues à prendre en charge.
- Fixer la durée de conservation des images et données extraites, ainsi que ce qui reste visible après confirmation.
- Définir les quotas, le budget et le comportement lorsque le quota est atteint.
- Valider le traitement des devises autres que XOF et le parcours de correction après création d’une écriture.

## Vérifications

Les deux tests de widgets ciblés ont réussi après correction d’une erreur de compilation initiale. L’analyse Dart ciblée a réussi sans erreur. Le SDK local plus récent signale des informations de dépréciation sur l’import Material.

Le verrou de dépendances du dépôt n’était pas résoluble avec le SDK local en mode strict. Les dépendances ont été résolues hors ligne pour les tests, puis `pubspec.lock` a été restauré. Les tests ont donc utilisé cette résolution locale. La suite Flutter complète et les appareils physiques restent à vérifier après validation.
