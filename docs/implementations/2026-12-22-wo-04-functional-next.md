# WO-04 — Parcours local et préparation de l’extraction

## Intégration

PR [#32](https://github.com/konateelhadjiibrahim9-rgb/Fintrace_Green/pull/32) fusionnée dans `main` le 2026-12-22. Head `3c464869580e0b36f4816472a8f4ef4bc069d615`; commit de fusion `2367cf81e2967586f2537a14f197f677b6fcb234`.

## Livré

Le journal entreprise propose appareil photo ou photothèque aux personnes déjà autorisées à poster. L’image sélectionnée est lue localement en mémoire pour l’aperçu. Les champs commerçant, date, montant entier XOF et catégorie sont corrigés avant reprise dans le formulaire de dépense WO-02. La caisse reste sélectionnable. Le type de l’écriture issue du reçu est fixé à sortie. L’enregistrement utilise la clé idempotente du journal.

La fiche du WO documente les dépendances à prévoir pour l’extraction automatique, le contrat multipart à sécuriser, les tests attendus et les décisions encore ouvertes. Aucun appel OCR/IA, envoi d’image, stockage persistant ou changement backend n’est inclus.

L’application disposait déjà de `image_picker`, de la permission caméra Android et des clés d’usage iOS. Les descriptions iOS précisent désormais l’usage pour les reçus.

## Vérifications

- `git diff --check` : réussi.
- `dart format` sur les fichiers Dart de la tranche : terminé sans erreur.
- `dart tool/wo_04/verify_receipt_draft.dart` : réussi.
- `dart analyze` ciblé : exit 0, 6 informations de lint/dépréciation, aucune erreur ni avertissement.
- `dart format --output=none --set-exit-if-changed` sur les 6 fichiers Dart : réussi, 0 fichier à reformater.
- `flutter test --no-pub --reporter expanded test/receipt_review_dialog_test.dart test/receipt_flow_prototype_test.dart` : réussi, 3 tests passés.
- `git diff --check` : réussi. `pubspec.lock` est inchangé.
- `pubspec.lock` est inchangé. La branche est basée sur `effbc48048e43929d2836ab04b271b0fdcb9bfee`, identique à `origin/main` au contrôle.

## Décisions restantes

Formats et taille des images, langues, quotas, rétention, seuil de confiance, traitement des devises autres que XOF et procédure de correction après écriture confirmée.
