# Proposition WO-14 — Secrets de release liés à des environnements protégés

## Constat

La PR interne #8 (`feat/ai-integration`, head `c6ce3df`) contient encore, dans son workflow `ci_cd.yml`, l’ancienne condition qui permet à un PR du dépôt canonique d’exécuter `Build Release AAB (Signed)`. Le run #45879093486 est `pull_request`; les étapes `Decode keystore`, `Create key.properties` et `Validate release keystore` ont réussi. Le build AAB a échoué ensuite, et le déploiement Play a été ignoré. Cela prouve que le job a reçu et utilisé les secrets de signature pour décoder et valider la clé ; cela ne prouve pas que leurs valeurs ont été divulguées dans les logs.

La protection main-only de WO-13 est maintenant sur `main`, mais le workflow d’une PR s’exécute depuis sa branche. Elle ne corrige donc pas rétroactivement le workflow encore ouvert de #8. Cette branche ne doit pas être modifiée directement par le présent travail.

## Proposition

- Référencer `release` depuis le job de build signé, et `play-internal` depuis le job Play.
- Dans les paramètres GitHub, autoriser uniquement la branche `main` pour ces environnements ; demander une approbation avant publication.
- Déplacer les secrets concernés dans les environnements, puis supprimer/révoquer les copies repository-level. Cette étape est nécessaire : un workflow PR ancien qui n’utilise pas d’environnement ne doit pas pouvoir lire un secret scope dépôt.
- Garder les builds et checks non signés sur PR.
- Appliquer la même vérification de scope à `staging`.

## Résultat attendu

Même si une branche interne restaure une condition permissive, ses jobs sans environnement ne voient aucun secret de dépôt ; ses jobs qui demandent `release`, `play-internal` ou `staging` sont refusés par les restrictions de branche de ces environnements.

## Incident et réponse

Les runs #14/#15 rapportés dans WO-13 et le run #45879093486 de la PR #8 doivent être traités comme des exécutions ayant chargé des secrets. Faire tourner/révoquer les secrets concernés et examiner les journaux d’accès. Cette proposition ne réalise pas la rotation.

## Limites

Les règles d’environnement et scopes de secrets sont des paramètres du dépôt GitHub, non des fichiers versionnés. Le code prépare les références d’environnement, mais le contrôle n’est pas complet tant que le propriétaire n’a pas configuré les restrictions, migré les secrets et retiré leurs copies dépôt.
