# Préparation produit des WO-04 à WO-10

## Objet et portée

Cette revue sépare les parcours de démonstration déjà intégrés des décisions nécessaires avant tout usage métier de production. Elle ne modifie aucun code et ne fixe aucun prix, taux légal, convention comptable ou droit d’accès qui n’ait pas été décidé par les responsables concernés.

## Décisions bloquantes communes

1. **Responsabilités et rôles.** Définir, pour chaque entreprise, qui peut consulter, préparer, confirmer, corriger et exporter les données. Préciser les autorisations pour les reçus, la paie, les dettes/créances, les rapports et les abonnements. Les rôles existants ne suffisent pas à déduire une permission paie ou comptable.
2. **Source de vérité et persistance.** Valider les collections, propriétaires, identifiants, dates effectives, dates d’enregistrement, immutabilité, rétention, effacement et reprise après erreur. Séparer les fixtures/données mémoire des données réelles et établir comment chaque source signale sa complétude.
3. **Contrat financier.** Faire approuver le plan de comptes, la base de constatation, les liens entre mouvements de caisse et obligations, les périodes, les corrections par contre-écriture, les arrondis et le rapprochement. Ne pas déduire qu’un encaissement est un produit ou qu’un décaissement est une charge.
4. **État et qualité des données.** Décider les règles de validation et les états incomplets. Une source absente ou en erreur doit rester distincte d’un montant nul, d’une période vide ou d’un rapport complet.
5. **Validation et responsabilité.** Nommer le référent produit/comptable de chaque contrat et obtenir une validation des exemples avant tout écran qui puisse être interprété comme un état, reçu, prix ou calcul approuvé.

## Décisions par WO

| WO | État intégré | Décisions bloquantes avant production |
|---|---|---|
| **04 — Reçus** | Sélection locale, correction manuelle et confirmation dans le journal. Aucun OCR/IA ni envoi d’image. | Décider formats et tailles, langues, champs obligatoires/absents, seuils et libellé d’incertitude, devises, quotas, timeout, rétention par défaut et consentement d’envoi. Définir le contrôle membre/entreprise, la permission d’écriture, l’idempotence après confirmation et la politique de correction d’une dépense déjà postée. Le document extrait doit rester un brouillon. |
| **05 — Paie** | Prototype de synthèse en mémoire avec XOF entiers, brut, retenues saisies et net. Aucun dépôt métier ni rôle de lecture paie. | Définir les rôles de lecture/préparation/validation, la confidentialité des fiches et agrégats, le cycle de période, les approbations et le traitement des corrections. Décider comment brut, retenues, net payé, dettes correspondantes et coût employeur se lient au journal. Aucun taux fiscal/social, retenue obligatoire ou règle contractuelle n’est proposé ici. |
| **06 — Stock, actifs, dettes et créances** | Modèle d’échéances et règlements XOF, avec idempotence. Le journal PME n’est pas lié à ces obligations. | Valider le plan de comptes et la base de constatation; traitement des factures, acomptes, règlements partiels, avoirs, frais, taxes, remises, annulations et corrections; valorisation du stock, coût des ventes, date de mise en service et méthode d’amortissement des actifs. Définir les rôles, le référentiel des tiers, la source d’ouverture des soldes et le rapprochement avec WO-02. Les conventions de coût moyen et d’amortissement restent des exemples de prototype. |
| **07 — Rapports** | Comparaison de périodes et prototype de trésorerie sur données démonstratives; pas d’état comptable de production. | Décider la définition des périodes et comparatifs, la complétude de chaque source, l’ouverture/clôture, le fuseau, la version des calculs, les corrections et les règles de présentation. Confirmer le traitement de la paie et des obligations de WO-05/06, les postes et le plan de comptes. Choisir le public cible et distinguer clairement rapport de gestion et état réglementaire. |
| **08 — Exports** | CSV de démonstration du rapport fictif WO-07; PDF/XLSX et accès production hors tranche. | Définir contenu, période, fuseau, devise, format, confidentialité et permissions propres à chaque export. Déterminer les sources exportables, le niveau de complétude, la gestion des données manquantes, la version et la signature éventuelle. Tant que WO-07 n’est pas un rapport métier validé, l’export ne doit pas être présenté comme un état comptable clôturé. |
| **09 — Premium, IA et ESG** | Parcours Premium/IA authentifié, contrôle d’entitlement serveur et fallbacks; charges utiles distantes plafonnées à 100 transactions datées. | Définir les plans et droits par fonctionnalité, la source d’entitlement et le comportement en cas d’indisponibilité, quotas/coûts, consentement et rétention des données envoyées à l’IA. Valider unités, facteurs, source et version des facteurs ESG, couverture des données et formulation des estimations. Les règles tarifaires et l’offre doivent être alignées avec WO-10. |
| **10 — Abonnements** | Comparaison démonstrative 2 500 × 12 = 30 000 XOF contre 25 000 XOF/an; aucun achat activé par le prototype. | Les montants de démonstration ne sont pas des tarifs approuvés. Produit/finance/juridique doivent décider prix, devise, taxes, période et renouvellement, essai, résiliation, échec, remboursement et litige. Définir le bénéficiaire individuel/entreprise, sièges et périmètre PME, entitlement, fournisseur, vérification des webhooks, rapprochement, facture/reçu et support admin. Aucune route de paiement réelle ne doit être activée avant validation de ces contrats. |

## Lots fonctionnels recommandés

### Lot A — Contrats métier et accès

Faire approuver une matrice de rôles par action et par entreprise, un dictionnaire de données commun (identité, devise XOF, dates et périodes), les états d’erreur/incomplet et les responsabilités de validation. Décider les politiques de confidentialité et rétention avant d’envoyer ou de persister des données sensibles.

### Lot B — Registre et règles comptables

Avec le référent comptable, définir événements immuables, relations source/contrepartie, corrections, ouverture/clôture et conventions de valorisation. Rattacher d’abord les obligations, la paie, les stocks et les actifs à WO-02 sans double comptabilisation. Construire des scénarios de rapprochement approuvés avant l’agrégation WO-07.

### Lot C — Données et parcours persistants

Remplacer progressivement les fixtures/en mémoire par des services persistants avec autorisation serveur, isolation entreprise, idempotence, journal d’audit et état explicite de complétude. Commencer par un seul parcours validé à la fois. Garder reçus et paie derrière leurs rôles décidés; aucun rôle n’est inféré de la capacité générique à écrire au journal.

### Lot D — Rapports et exports

Livrer un rapport de gestion dont les sources et écarts sont visibles, puis seulement ses exports. Vérifier les périodes, fuseaux, paiements décalés, transferts, doublons et sources manquantes. Garder les prototypes CSV/PDF/XLSX étiquetés démonstration jusqu’à validation.

### Lot E — Offres, entitlements et IA/ESG

Faire valider l’offre et les droits avant d’activer le parcours d’achat. Ajouter ensuite le fournisseur de paiement et les traitements signés/idempotents. Séparément, valider les quotas IA et la méthode ESG avec provenance/version des facteurs et limites d’interprétation. Garder le fallback incapable de transformer une erreur d’authentification ou une source incomplète en absence de dépense.

## Ordre de passage proposé

1. Décisions du Lot A, puis contrat comptable du Lot B.
2. Choisir un premier parcours persistant du Lot C avec responsable métier et tests d’accès/erreur.
3. Valider les agrégats WO-07 avant toute exportation WO-08 de production.
4. Décider indépendamment les règles d’abonnement WO-10 et les droits/coûts IA/ESG WO-09 avant activation réelle.

Cet ordre est une recommandation de dépendances. Il ne remplace pas un GO de mise en œuvre pour chaque lot.

## Propositions de WO assignables

Les lots ci-dessous sont des propositions de cadrage. Chaque WO devrait être assigné après nomination de son responsable produit et du valideur métier concerné. Les décisions signalées comme préalables doivent être consignées dans la fiche avant l’ouverture de l’implémentation.

### WO-16 — Accès, données et responsabilités transverses

- **Dépendances :** aucun changement applicatif. Atelier produit avec responsables entreprise, confidentialité et comptabilité.
- **Décisions à rendre :** matrice rôle/action/ressource, catégories de données sensibles, propriétaire des données, règles d’erreur/incomplétude, rétention et correction.
- **Critères d’acceptation :** chaque action WO-04 à WO-10 a un rôle autorisé et un refus attendu; chaque donnée sensible a source, propriétaire, visibilité et règle de conservation; les erreurs, absences et valeurs nulles ont des états distincts; les décisions et responsables sont consignés et approuvés.

### WO-17 — Contrat comptable des obligations, stocks, actifs et paie

- **Dépendances :** WO-01 et WO-02, puis WO-16. Le référent comptable doit valider les exemples avant toute écriture automatique.
- **Décisions à rendre :** plan de comptes, base de constatation, liens entre obligation, règlement et journal, corrections, périodes, valorisation des stocks, traitement des actifs, brut/retenues/net et absence de double comptabilisation.
- **Critères d’acceptation :** scénarios approuvés pour création, paiement, règlement partiel, correction et rejeu montrent les mouvements attendus; chaque événement est relié à sa source et sa contrepartie; les totaux de test se rapprochent des mouvements WO-02; aucune convention n’est codée sans décision écrite.

### WO-18 — Parcours persistant de reçu et brouillon vérifiable (WO-04)

- **Dépendances :** WO-02 et WO-16; contrat d’envoi et de conservation approuvé. Le fournisseur IA peut rester hors première tranche.
- **Décisions à rendre :** formats/taille/langues, champs absents, devises prises en charge, quotas, seuils et formulation d’incertitude, rétention et consentement.
- **Critères d’acceptation :** upload explicite, authentifié et isolé par entreprise; validation du type réel et des limites; brouillon éditable sans écriture avant confirmation; échec, timeout et données ambiguës visibles; confirmation idempotente; comportement de rétention vérifié; tests couvrent refus d’accès, fichier invalide, rejeu et aucune création avant validation.

### WO-19 — Rôles et registre de synthèse de paie (WO-05)

- **Dépendances :** WO-01/02, WO-16 et WO-17. Les décisions sociales et fiscales doivent être fournies par leurs responsables, sans être déduites par l’équipe.
- **Décisions à rendre :** lecteurs, préparateurs, approbateurs; séparation des fiches et agrégats; périodes et états; traitement comptable des paiements et retenues; règles de correction.
- **Critères d’acceptation :** accès refusé par défaut aux rôles non autorisés et testé entre entreprises; persistance versionnée des fiches et périodes; agrégats reproductibles à partir des fiches; les montants affichés sont reliés à leur source; aucun taux ou retenue légale n’est ajouté sans approbation documentée.

### WO-20 — Rapprochement opérationnel PME (WO-06)

- **Dépendances :** WO-01/02, WO-16 et WO-17.
- **Décisions à rendre :** tiers, soldes d’ouverture, valorisation stock, immobilisations et lien règlement/journal.
- **Critères d’acceptation :** mouvements et règlements persistés sont auditables et idempotents; soldes sont recalculables depuis les événements; exemples approuvés couvrent règlement partiel, dépassement refusé, correction et rejeu; aucun règlement ne crée automatiquement une seconde charge/recette; rapprochement documenté avec WO-02.

### WO-21 — Rapport de gestion complet (WO-07)

- **Dépendances :** contrats sources de WO-02, WO-17, WO-19 et WO-20; WO-16.
- **Décisions à rendre :** périmètre du rapport, comparatif, calendrier et fuseau, complétude, ouverture/clôture, classification des postes et corrections.
- **Critères d’acceptation :** rapport porte entreprise, période, devise, version, couverture des sources et état de complétude; totaux se rapprochent des événements retenus; données manquantes ne sont pas transformées en zéro ni en rapport complet; périodes, paiements décalés, transferts et rejeux ont des cas de test approuvés; libellé identifie le rapport comme gestion ou réglementaire selon décision.

### WO-22 — Exports de production (WO-08)

- **Dépendances :** WO-21 validé. Aucun export de production avant validation de la source rapport.
- **Décisions à rendre :** formats, contenu, permissions, visibilité des données manquantes, signature éventuelle et politique de stockage/téléchargement.
- **Critères d’acceptation :** chaque export porte entreprise, période, devise et statut de complétude; son contenu correspond exactement au rapport source versionné; permission et isolation testées; génération échoue explicitement si le rapport n’est pas complet; les exports démo restent identifiés comme tels.

### WO-23 — Entitlements Premium et contrat commercial (WO-10)

- **Dépendances :** décision produit/finance/juridique sur offres et conditions; WO-16. L’interface Premium de WO-09 dépend de ce contrat d’entitlement.
- **Décisions à rendre :** prix/devise/taxes, période, renouvellement, bénéficiaire, PME/sièges, annulation, échec, remboursement, litige, justificatif, fournisseur et droits par offre.
- **Critères d’acceptation :** catalogue approuvé et versionné; un mapping explicite offre→droits est validé; état d’abonnement est source serveur, jamais un paramètre client; événements de paiement signés/idempotents; transitions testées sans activation sur paiement en attente/échec; rapprochement et reçu suivent les décisions approuvées; aucun tarif démo n’est traité comme tarif réel.

### WO-24 — Données IA/ESG et quotas (WO-09)

- **Dépendances :** matrice d’entitlement WO-23, WO-16 et contrat de source des transactions WO-21.
- **Décisions à rendre :** fonctionnalités concernées, quotas/coûts, données envoyées, consentement, rétention, comportement hors ligne et fournisseur; pour ESG, sources, unités, version et date d’effet des facteurs et limites de couverture.
- **Critères d’acceptation :** contrôle serveur pour chaque capacité payante; appels limités aux données nécessaires; auth et erreurs distinctes d’un résultat vide; période et fuseau explicites; provenance/version des facteurs attachée aux résultats ESG; agrégation testée sur jeux connus; pas d’invention de profil ni de facteur; limites/estimations expliquées à l’écran.

## Portes de décision avant assignation

1. Confirmer les responsables produit, comptable et confidentialité pour WO-16/17.
2. Choisir le premier parcours persistant à financer parmi reçu, paie et obligations, selon les rôles réellement disponibles.
3. Ne lancer WO-21 qu’après approbation des contrats de données de ses sources.
4. Ne lancer les exports de production, paiements réels ni activation Premium qu’après les validations préalables WO-22/23/24.

Les identifiants WO-16 à WO-24 sont provisoires. Ils sont absents des fiches et propositions présentes dans `docs/work-orders` et `docs/proposals` sur cette branche. WO-15 n’est pas réutilisé, car une proposition WO-15 existe dans un worktree actif séparé. Le coordinateur doit confirmer la disponibilité de ces numéros et leur attribution avant création des fiches définitives.

## Limites de cette revue

La revue s’appuie sur les fiches et comptes rendus des WO-04 à WO-10 présents dans le dépôt. Elle ne constitue ni avis juridique/fiscal, ni validation d’un plan comptable, ni choix commercial. Aucun code, schéma de production ou paramètre de sécurité n’est modifié.
