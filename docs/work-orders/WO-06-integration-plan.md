# Plan d’intégration du prototype WO-06

## État et portée

Plan soumis à revue. Les conventions du prototype restent provisoires. Aucune mise en production ni modification applicative n’est autorisée par ce document.

Le prototype en mémoire se trouve sous `backend/src/prototypes/wo06.js`, avec sa démonstration et ses tests dans ce même dossier. Il est réuni au présent plan sur `codex/wo-06-integration-plan`, créé depuis `origin/main` à `7362464`. Le checkout du prototype d’origine reste conservé.

La première tranche envisagée couvre les articles en unités entières, les montants XOF entiers, le coût moyen pondéré mobile, les fiches d’actifs avec dotations linéaires mensuelles et les règlements partiels de dettes et créances. Les exemples sont fictifs. Les taxes, devises multiples, quantités fractionnaires, cessions complexes et états réglementaires restent hors de cette tranche.

## Étapes proposées

1. **Valider les conventions.** Faire approuver par le référent comptable la base d’engagement, le plan de comptes minimal, la contrepartie des réceptions à facturer, le départ des dotations et les règles de correction et de clôture. Consigner les décisions et leur date d’effet. Aucun taux ni seuil légal n’est présumé.
2. **Stabiliser les événements métier.** Reprendre les calculs du prototype avec des dates effectives, références de documents et liens entre événements. Définir les mouvements de réception et sortie, les échéances des actifs, les factures et leurs allocations. Fixer le traitement des retours et corrections avant d’autoriser ces opérations. Conserver les événements validés et tracer toute contre-écriture.
3. **Concevoir la persistance.** Prévoir les sous-registres par entreprise pour articles, mouvements, actifs, dotations, tiers, documents et règlements. Définir les champs sources, les soldes calculés, les dates et les index nécessaires aux consultations. Vérifier que les soldes se reconstruisent à partir des événements. Les noms et schémas restent à confirmer.
4. **Relier les règlements à WO-02.** Prévoir une transaction unique pour le règlement, son allocation, le solde ouvert, l’écriture de caisse, les agrégats et le résultat du rejeu. Adapter l’orchestration du journal existant pour partager la transaction. Une facture constate la charge ou le produit une fois. Un règlement est un flux de trésorerie et solde la dette ou créance. Préserver cette distinction dans les catégories et les rapports.
5. **Exposer les opérations métier.** Définir les commandes de réception, sortie, facture, règlement et dotation ainsi que les consultations et rapprochements. Préciser les erreurs pour stock ou caisse insuffisants, montant excessif, période invalide et clé de rejeu réutilisée avec un contenu différent. Valider les rôles métier et le périmètre entreprise avec le coordinateur.
6. **Connecter les vues.** Présenter les soldes, historiques, échéances et écarts dans les vues PME. Afficher le statut calculé des documents et le détail des mouvements. Garder les actions de correction hors de la première interface tant que leur politique n’est pas validée.
7. **Vérifier avant déploiement.** Exécuter les tests de calcul, de rejeu, de concurrence, de rapprochement et d’intégration à WO-02 sur des données synthétiques. Préparer une reprise et un rapprochement des données initiales si des données existantes doivent être importées. Soumettre les résultats au référent comptable et au coordinateur avant toute ouverture en production.

## Exemples de rapprochement

| Sous-registre | Calcul sur données fictives | Contrôle attendu |
| --- | --- | --- |
| Stock | 10 × 1 000 puis 10 × 1 400 donnent 24 000 pour 20 unités. Sortie de 5 à 1 200. | 15 unités et 18 000 XOF. Un cache à 17 999 signale un écart de −1 XOF. |
| Dette | Facture de charge 12 000, règlement 5 000. | Dette ouverte 7 000 XOF. Le second règlement de 7 000 solde la dette sans nouvelle charge. |
| Créance | Facture de prestation 9 000, encaissement 4 000. | Créance ouverte 5 000 XOF. Le produit reste 9 000. |
| Actif | Coût 120 000, valeur résiduelle 12 000, durée 36 mois. | Base 108 000, dotation 3 000 par mois. Après deux mois, valeur nette 114 000 XOF. |
| Caisse | Ouverture 20 000, paiement 5 000, encaissement 4 000. | Solde 19 000 XOF. Une caisse affichant 19 100 présente un écart de +100 XOF. Les dotations ne modifient pas la caisse. |

Pour chaque événement, comparer débits et crédits selon les lignes proposées. Pour chaque sous-registre, comparer les sommes des événements aux soldes matérialisés. Pour la caisse, comparer le solde d’ouverture augmenté des entrées et transferts reçus, diminué des sorties et transferts émis, au solde enregistré dans WO-02. Un rejeu doit conserver les mêmes soldes et références. En cas d’écart, conserver le détail, identifier la source et soumettre une correction tracée. Aucun ajustement automatique de solde n’est prévu.

## Critères de passage

- Les exemples ci-dessus produisent les valeurs attendues et les écarts volontaires sont détectés.
- Une sortie au-delà du stock, un règlement supérieur au solde ouvert ou un décaissement supérieur à la caisse ne modifient aucun solde.
- Deux règlements concurrents ou un rejeu ne créent pas de double allocation ni de double mouvement de caisse.
- Une dotation déjà confirmée ne se répète pas et le cumul ne dépasse pas la base amortissable.
- Les écritures proposées sont équilibrées, les montants restent entiers et les flux WO-02 ne sont pas additionnés aux produits et charges déjà constatés.
- Les résultats de rapprochement et les décisions comptables sont revus avant production. Les états WO-07 devront distinguer flux de caisse et résultat comptable.

## Décisions comptables encore nécessaires

- Confirmer la comptabilité d’engagement et le plan de comptes, notamment pour les réceptions non facturées, leur facture et le coût des ventes.
- Confirmer le premier mois d’amortissement, les durées, valeurs résiduelles, seuils éventuels et le traitement des cessions.
- Définir les corrections rétroactives, la recomposition du coût moyen des mouvements suivants, les dates autorisées et la clôture des périodes.
- Valider les rôles de validation, les justificatifs, les règles d’arrondi et la procédure de traitement des écarts.
- Confirmer avec WO-07 les données nécessaires aux états et avec WO-02 la classification des règlements. Les conventions illustratives ne constituent pas une validation réglementaire.
