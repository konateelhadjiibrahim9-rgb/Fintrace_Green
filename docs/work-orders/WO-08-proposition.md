# WO-08 — Proposition des exports comptables

## État

Proposition documentaire pour revue. Aucun développement autorisé à ce stade.
La réalisation dépend de la validation et de l’intégration de WO-07, qui dépend de WO-02, WO-05 et WO-06.

## Contrat proposé

Les exports reprennent les valeurs de la version du rapport WO-07 sélectionnée, avec période, devise, date de clôture et version. Aucun recalcul indépendant des montants dans les formats. Le fuseau de référence est Abidjan. Les transferts internes et la paie suivent les règles validées dans WO-07.

| Format | Contenu proposé |
| --- | --- |
| PDF | Titre, période, devise, version, synthèse et détail du résultat. Actif et passif pour le bilan annuel. Pagination et en-têtes répétés. |
| CSV | UTF-8, séparateur point-virgule, dates ISO 8601, colonnes documentées, montants décimaux sans séparateur de milliers. Une ligne par écriture source si le rapport la fournit. |
| Excel | Classeur XLSX avec feuilles Journal, Synthèse et Annexes. Montants numériques et dates typées. Les annexes expliquent les agrégats et la version. |

Le journal dépend de la disponibilité des écritures dans le contrat WO-07. Si elles ne sont pas disponibles, définir avec son responsable une source rapprochée avant de promettre cet onglet.

## Exemple fictif

Entreprise Démo, décembre 2026, XOF, version 1. Revenus 150 000, charges 90 000, résultat 60 000. Ces montants illustrent uniquement la synthèse. Le détail des écritures doit se rapprocher des totaux.

## Parcours et confidentialité

Flutter propose période et format, puis téléchargement et partage confirmé par la personne. Auditer report_repository, report_provider et report_export_service avant raccordement. Le backend applique les droits de l’entreprise et reprend la version du rapport. Si un stockage temporaire est retenu, définir une durée d’accès limitée et une suppression des fichiers. Les journaux techniques excluent les montants et le contenu des exports.

## Critères de validation

- Même version, période, devise et totaux dans les trois formats.
- Vérifier accents, dates, décimales, pagination PDF et types des cellules XLSX.
- Vérifier bilan annuel équilibré et rapprochement avec les sources WO-07.
- Traiter explicitement un rapport vide et un volume important sans perte de lignes.
- Vérifier les droits par entreprise et le refus d’accès à une autre entreprise.
- Vérifier téléchargement, partage confirmé et expiration des fichiers temporaires si utilisés.

## Décisions à valider

- Convention décimale CSV et présence éventuelle d’un marqueur UTF-8.
- Colonnes du journal et annexes obligatoires selon le contrat final WO-07.
- Export des seuls rapports clôturés ou inclusion des brouillons identifiés.
- Durée de disponibilité et limites de volume.
- Validation des définitions comptables et des versions par le responsable WO-07 et un expert-comptable.
