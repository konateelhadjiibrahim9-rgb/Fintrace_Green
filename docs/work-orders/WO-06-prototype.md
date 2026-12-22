# Prototype métier WO-06

## Portée

Prototype autonome en mémoire sur données fictives, sans API, persistance ni connexion aux données de production. Il illustre le coût moyen pondéré mobile en unités entières et XOF, les fiches d’actifs, les dotations mensuelles linéaires et les règlements partiels de dettes et créances.

La comptabilité d’engagement, les lignes de comptes illustratives, le premier mois de dotation et les corrections rétroactives restent soumis au référent comptable avant toute production. Aucun taux ni seuil légal n’est présumé. Le prototype reçoit explicitement le premier mois, sans déterminer une date réglementaire.

## Conventions de démonstration

- Chaque réception augmente quantité et valeur. Une sortie consomme la proportion de la valeur courante correspondant à la quantité sortie. L’arrondi au XOF est effectué à la moitié vers le haut. La dernière sortie prend toute la valeur restante.
- Les réceptions utilisent une contrepartie provisoire « Réceptions à facturer ». Le rapprochement des factures de stock et les corrections rétroactives restent à concevoir. Les factures de charge et de prestation illustrent séparément la constatation d’une dette ou créance.
- Une dotation linéaire répartit le coût diminué de la valeur résiduelle sur le nombre de mois fourni. Le cumul arrondi détermine la dotation du mois et garantit le total final. Aucun flux de caisse n’est créé.
- Un règlement réduit le solde ouvert et modifie la caisse une seule fois. Le produit ou la charge figure à la facture. Les commandes sont identifiées en mémoire pour illustrer le rejeu et les conflits.
- Les lignes équilibrées sont des libellés conceptuels. Le journal de caisse WO-02 n’est pas modifié par ce prototype. La persistance, l’intégration atomique à WO-02, les rôles et les corrections restent à traiter avant production.

## Exemples fictifs

| Cas | Entrée | Résultat attendu |
| --- | --- | --- |
| Stock | 10 × 1 000 puis 10 × 1 400, sortie 5 | Coût de sortie 6 000, reste 15 unités pour 18 000 XOF |
| Dette | Facture 12 000, paiement 5 000 | Reste 7 000 XOF |
| Créance | Facture 9 000, encaissement 4 000 | Reste 5 000 XOF |
| Actif | Coût 120 000, résiduel 12 000, 36 mois | Dotation 3 000 par mois, valeur nette 114 000 après deux mois |
| Caisse | Ouverture 20 000, paiement 5 000, encaissement 4 000 | Solde 19 000 XOF |

## Rapprochement

Le prototype reconstruit les quantités et valeurs, soldes ouverts, valeurs nettes et caisses depuis les variations enregistrées. Il signale les écarts avec les soldes matérialisés et les écritures dont les débits et crédits diffèrent. La démonstration altère ensuite volontairement le cache du stock d’un XOF pour rendre un écart visible. Ce mécanisme en mémoire ne garantit pas la durabilité ni l’atomicité en production.

## Vérification locale

Depuis la racine du dépôt, exécuter `node backend/src/prototypes/wo06.demo.js` pour afficher les exemples et l’écart volontaire. Exécuter `node --test backend/src/prototypes/wo06.test.cjs` pour vérifier les calculs, arrondis, règlements, rejeux et écarts. Le fichier utilise le moteur de tests Node et reste hors de la découverte automatique de Jest.

## Décisions avant production

Faire valider la base d’engagement et le plan de comptes, le départ et les durées d’amortissement, le traitement des réceptions non facturées et les corrections rétroactives. Définir les clôtures, les rôles de validation et le rapprochement avec WO-02 avant toute intégration.
