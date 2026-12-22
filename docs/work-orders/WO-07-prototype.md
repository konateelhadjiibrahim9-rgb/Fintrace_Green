# Prototype WO-07 de trésorerie

## Portée

Prototype Node en mémoire sur une entreprise fictive, sans API ni persistance. Il produit un rapport mensuel ou annuel en XOF. Il ne produit ni résultat comptable ni bilan actif/passif. Ces états attendent les sources persistantes et les conventions validées.

## Périodes et couverture

- Un mois est fourni sous la forme `AAAA-MM` et une année sous la forme `AAAA`. Les bornes sont des dates civiles, début inclus et fin exclue. Les dates des événements sont déjà exprimées en date civile à Abidjan.
- Les ouvertures sont connues à la date de début de couverture. Les flux antérieurs à la période reconstruisent son ouverture. Les flux à la borne de fin appartiennent à la période suivante.
- La source déclare si la couverture est complète. Si elle ne couvre pas la période ou si elle est déclarée incomplète, les totaux sont indisponibles. Une période complète sans mouvement peut afficher zéro.
- Les entrées et sorties sont séparées des transferts. Un transfert réduit une caisse et augmente l’autre sans modifier le total consolidé.

## Exemple fictif

La caisse ouvre décembre à 500 000 XOF et reçoit 40 000. En janvier elle paie 310 000 et transfère 40 000 à une banque initialement à zéro. Janvier ouvre à 540 000 et clôture à 230 000 consolidés. La caisse termine à 190 000 et la banque à 40 000. Le transfert apparaît dans les deux sens pour 40 000 et son effet consolidé est nul.

Une clôture déclarée de 190 100 pour la caisse signale un écart de +100 XOF. Sans clôture de référence, le rapprochement est indisponible ou partiel. La somme des flux des mois doit égaler les flux annuels à couverture et périmètre identiques. La clôture annuelle doit égaler celle du dernier mois.

Le scénario annuel complet suppose une ouverture de 500 000 au 1er janvier 2026 et aucun flux avant décembre. Il clôture à 540 000. La fixture initiale ne couvre que décembre 2026 et janvier 2027, donc son rapport annuel 2026 reste incomplet.

## Vérification locale

- `node backend/src/prototypes/wo07.demo.js` affiche les rapports et un écart volontaire.
- `node --test backend/src/prototypes/wo07.test.cjs` vérifie les bornes, transferts, cumuls, données incomplètes, écarts et entrées invalides.

## Bilan de livraison pour revue

- Les 6 tests Node ont réussi, sans échec ni test ignoré. Les contrôles syntaxiques des fichiers Node et `git diff --check` ont réussi.
- La démonstration a produit une clôture mensuelle consolidée de 230 000 XOF, une année complète à 540 000 XOF et un rapport annuel incomplet sans totaux. Elle a détecté l’écart volontaire de +100 XOF.
- Livrables sous `backend/src/prototypes/` avec le calcul, la fixture, la démonstration et les tests. La fiche et la proposition WO-07 décrivent la portée et les décisions restantes.
- Aucun test applicatif complet ni intégration aux sources persistantes. Le résultat comptable, le bilan et les comparatifs comptables attendent les conventions validées et les sources nécessaires.

## Limites avant production

La déclaration de couverture et les soldes d’ouverture sont fournis par la fixture. En production, leur exhaustivité devra être démontrée sur les sources persistantes WO-02. Les dates, clôtures et corrections devront suivre les conventions validées. La comparaison N-1 et les états comptables restent à cadrer avec le référent comptable.
