# Proposition — WO-13 : isolation des secrets de release

**État :** proposition pour revue uniquement. Aucun workflow n’a été modifié.

## Constat vérifié sur `origin/main` (`b9b12fe`)

- `ci_cd.yml` déclenche sur `push` et `pull_request` vers `main` et `develop`.
- Le job `build_release` expose `ANDROID_KEYSTORE_BASE64`, les mots de passe et l’alias dès que l’événement n’est pas un PR **ou** que le PR vient du même dépôt. La seconde condition inclut les PR internes et permet au code fusionné du PR d’exécuter les étapes signées avec les secrets.
- Le job `deploy_internal_testing` demande seulement `workflow_dispatch` et le booléen `publish_play_internal`. Le dispatch peut sélectionner une branche ; cette condition ne limite pas la référence à `main`.
- `staging-e2e.yml` est aussi dispatchable et son job `staging-e2e` reçoit des secrets de staging. La condition vérifie l’input, mais pas `github.ref` ; le code de la branche choisie peut donc être le code exécuté avec ces secrets.
- `flutter.yml` n’emploie pas de secrets et fournit des checks Flutter et builds non signés sur PR.
- Les jobs d’analyse, debug et scan de `ci_cd.yml` ne référencent pas les secrets de release ; conserver leur exécution en PR.
- Les secrets ont été chargés dans les runs #14 et #15. Recommander la rotation/révocation des secrets concernés et l’examen des journaux d’accès ; cette proposition ne réalise pas cette rotation.

## Contrat proposé

1. **Checks PR sans secret.** Garder `analyze`, `backend_unit`, `build_debug` et `security_scan` sur PR. Définir des permissions minimales au niveau workflow/job (`contents: read`) et ne pas injecter de secrets dans ces jobs.
2. **Aucun build signé sur PR.** Conditionner le job signé à `github.ref == 'refs/heads/main'` et à un événement explicitement autorisé (`push` ou `workflow_dispatch`). Supprimer le chemin spécial pour PR internes. Un PR interne et un PR fork doivent produire le même ensemble de jobs sans secret.
3. **Publication manuelle depuis main seulement.** Le job Play exige à la fois dispatch, input d’opt-in vrai, référence `main` et réussite du build signé de ce même run. La clé Play reste dans ce seul job, avec environnement protégé si configuré.
4. **Staging manuel depuis main seulement.** Le job E2E qui reçoit les secrets staging exige `github.event_name == 'workflow_dispatch'`, l’opt-in staging et `github.ref == 'refs/heads/main'`. Garder l’approbation et les restrictions de branches de l’environnement `staging` comme défense supplémentaire. Le dispatch d’une branche non-main ne doit pas lancer de job secret.
5. **Checks non signés préservés.** Ne pas déplacer les checks PR derrière le job de build signé ni les faire dépendre de secrets ou de l’environnement de déploiement.

## Matrice de validation proposée

| Événement/référence | Checks non signés | Build signé / secrets | Publication ou staging |
| --- | --- | --- | --- |
| PR interne vers main | Exécutés | Aucun | Aucun |
| PR fork vers main | Exécutés | Aucun | Aucun |
| Push main | Exécutés | Build signé autorisé selon la règle retenue | Play seulement par dispatch opt-in ; staging seulement par dispatch opt-in |
| Dispatch sur main, opt-in faux | Exécutés | Build signé contrôlé selon politique explicite | Aucun déploiement |
| Dispatch sur main, opt-in vrai | Exécutés | Build signé depuis main | Déploiement explicite, protégé |
| Dispatch sur branche non-main | Checks sans secrets si souhaités | Aucun | Aucun job secret, y compris staging |

## Incident et recommandation

Les secrets ont été chargés dans les runs #14 et #15. Le propriétaire devrait faire tourner ou révoquer les secrets concernés, puis examiner les journaux d’accès pour la période des runs. Cette action opérationnelle est hors du présent changement et n’a pas été exécutée.

## Points à trancher avant l’implémentation

- Confirmer si le build signé doit être produit à chaque push `main` ou uniquement par dispatch manuel. Dans les deux cas, il ne reçoit que le code déjà intégré à `main`.
- Vérifier la configuration réelle de l’environnement `staging` (approbateurs et restrictions de branches) et des environnements Play dans GitHub ; le dépôt ne permet pas d’en prouver l’état.
- Confirmer la politique de `develop` : les checks non signés peuvent y rester, mais aucun secret ne doit y être exposé tant que la branche n’est pas une référence de confiance explicitement approuvée.

**Décision demandée :** valider cette proposition et donner le GO avant toute modification de workflow.
