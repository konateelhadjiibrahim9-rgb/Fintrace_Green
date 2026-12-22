# WO-04 — Parcours local et préparation de l’extraction

## Livré

Le journal entreprise propose appareil photo ou photothèque aux personnes déjà autorisées à poster. L’image sélectionnée est lue localement en mémoire pour l’aperçu. Les champs commerçant, date, montant entier XOF et catégorie sont corrigés avant reprise dans le formulaire de dépense WO-02. La caisse reste sélectionnable. Le type de l’écriture issue du reçu est fixé à sortie. L’enregistrement utilise la clé idempotente du journal.

La fiche du WO documente les dépendances à prévoir pour l’extraction automatique, le contrat multipart à sécuriser, les tests attendus et les décisions encore ouvertes. Aucun appel OCR/IA, envoi d’image, stockage persistant ou changement backend n’est inclus.

L’application disposait déjà de `image_picker`, de la permission caméra Android et des clés d’usage iOS. Les descriptions iOS précisent désormais l’usage pour les reçus.

## Vérifications

- `git diff --check` : réussi.
- `dart format` sur les fichiers Dart de la tranche : terminé sans erreur.
- `dart analyze` ciblé : terminé avec 7 informations de dépréciation/imports, aucune erreur ni aucun avertissement. Pas de correctif automatique appliqué à des imports Flutter dépréciés.
- `flutter test --no-pub test/receipt_review_dialog_test.dart test/receipt_flow_prototype_test.dart` et l’essai isolé du test de dialogue sont restés sans sortie; ils ont été interrompus. `flutter --version` est également resté sans sortie et a été interrompu. Aucun test widget n’est donc déclaré réussi.
- `pubspec.lock` est inchangé. La branche est basée sur `effbc48048e43929d2836ab04b271b0fdcb9bfee`, identique à `origin/main` au contrôle.

## Décisions restantes

Formats et taille des images, langues, quotas, rétention, seuil de confiance, traitement des devises autres que XOF et procédure de correction après écriture confirmée.
