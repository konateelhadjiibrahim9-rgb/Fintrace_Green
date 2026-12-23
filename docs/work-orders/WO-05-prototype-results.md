# WO-05 — Résultats du prototype métier

## Périmètre

Prototype Dart en mémoire pour une entreprise fictive. Aucun accès réseau, aucune persistance, aucune intégration à l’application ou au journal comptable. Les rôles, la confidentialité et le traitement comptable du brut et des retenues restent à valider avant production.

## Choix

- Un mois civil identifie la période de paie. La date civile de paiement est enregistrée séparément.
- Les montants XOF sont des entiers non négatifs, bornés à 9 007 199 254 740 991 pour garder une représentation exacte sur le Web. Le salaire de base doit être positif.
- Les primes et retenues sont saisies avec un libellé. Brut = base + primes. Net = brut − retenues. Les retenues ne peuvent dépasser le brut.
- La saisie entière refuse les fractions. Une conversion décimale explicite arrondit à l’unité la plus proche, avec les demis vers le haut. Elle travaille sur une chaîne décimale pour éviter les approximations flottantes. Cette convention doit être confirmée par le métier.
- Une fiche est unique par personne et mois. Une confirmation intégrale débite le solde fictif une seule fois. Un rejeu identique renvoie la confirmation existante. Une date ou une caisse différente est refusée. Un net nul ou un solde insuffisant ne produit aucun débit.

## Exemple fictif

Pour décembre 2026, une base de 300 000 XOF et une prime de 30 000 XOF donnent 330 000 XOF brut. Une retenue saisie de 20 000 XOF donne 310 000 XOF net. Un paiement le 3 janvier 2027 fait passer une caisse fictive de 500 000 à 190 000 XOF. Rejouer la confirmation laisse le solde à 190 000 XOF.

Aucun taux légal n’est utilisé. Le débit simulé du net ne constitue pas une écriture comptable de production. Le coût employeur et le règlement des retenues restent à définir.

## Vérifications exécutées

- Formatage Dart des deux fichiers du prototype effectué.
- `dart tool/wo_05/verify_payroll.dart` a réussi les six groupes de vérifications, avec un code de sortie 0. Ils couvrent les bornes, les arrondis, les totaux, l’unicité, le rejeu et les échecs sans débit.
- `dart analyze lib/domain/payroll/payroll_prototype.dart tool/wo_05/verify_payroll.dart` a terminé avec « No issues found! » et un code de sortie 0.
- Le formatage a signalé que les dépendances de `analysis_options.yaml` ne sont pas résolues dans ce checkout. L’analyse ciblée a néanmoins réussi. La suite Flutter complète n’a pas été exécutée.

## Limites

La simulation est synchrone et limitée au processus. Elle ne garantit pas l’idempotence entre plusieurs appareils ou après redémarrage. Aucun paiement réel, aucune correction après paiement et aucune règle sociale ou fiscale ne sont mis en œuvre. Les décisions métier et comptables de la proposition restent ouvertes.