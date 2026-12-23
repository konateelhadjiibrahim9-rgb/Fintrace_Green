# FinTrace Green — Référence de configuration de production

## Règle de sécurité

Ce document décrit les noms de variables, les projets et les emplacements de
configuration. Il ne contient aucune valeur secrète. Les clés privées, mots de
passe, tokens, certificats et credentials doivent rester dans Render, GitHub
Actions ou dans des fichiers locaux ignorés par Git.

Ne jamais committer, afficher dans les logs ou transmettre dans un rapport :

- `FIREBASE_PRIVATE_KEY` ou un compte de service Firebase ;
- `JWT_SECRET`, `ADMIN_PASSWORD` ou les mots de passe SMTP/SMS ;
- une clé privée, un mot de passe ou un alias de signature Android ;
- un fichier `.env`, `serviceAccountKey.json`, `android/key.properties` ou un
  keystore.

## A. Backend Render — `fintrace-backend`

Service : `fintrace-backend`

API de production actuellement utilisée :
`https://fintrace-backend-5scs.onrender.com/api`

Health check : `/api/health`

Projet Firebase : `fintrace-green-pro`

Variables attendues dans Render :

| Variable | Rôle | Stockage |
| --- | --- | --- |
| `NODE_ENV=production` | Mode d’exécution | Valeur Render |
| `FIREBASE_PROJECT_ID=fintrace-green-pro` | Projet Firebase Admin | Valeur Render |
| `FIREBASE_CLIENT_EMAIL` | Identité Firebase Admin | Secret Render |
| `FIREBASE_PRIVATE_KEY` | Clé privée Firebase Admin | Secret Render |
| `JWT_SECRET` | Signature des tokens backend | Secret Render |
| `ADMIN_EMAIL` | Compte administrateur prévu | Render |
| `ADMIN_PASSWORD` | Mot de passe administrateur si utilisé | Secret Render |
| `CORS_ORIGIN` | Origines autorisées | Render |

Intégrations optionnelles, à activer uniquement si elles sont configurées et
nécessaires :

- Africa’s Talking : `AT_USERNAME`, `AT_API_KEY`, `AT_SENDER_ID` ;
- SMTP : `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASS` ;
- Vertex AI : `VERTEX_AI_LOCATION` (par défaut `us-central1`). Le client
  Vertex utilise l’identité Google/Firebase du runtime ; aucun credential ne
  doit être ajouté au dépôt.

Les variables de fournisseurs non utilisés doivent rester absentes ou
désactivées. Les valeurs de production sont gérées exclusivement dans Render.

## B. Admin Panel Render — `fintrace-admin-panel`

URL publique : `https://fintrace-admin-panel.onrender.com`

API configurée dans le build actuellement servi :
`https://fintrace-backend-5scs.onrender.com/api`

Projet Firebase : `fintrace-green-pro`

Variables injectées au build :

- `VITE_API_URL` ;
- `VITE_FIREBASE_API_KEY` ;
- `VITE_FIREBASE_AUTH_DOMAIN` ;
- `VITE_FIREBASE_PROJECT_ID` ;
- `VITE_FIREBASE_STORAGE_BUCKET` ;
- `VITE_FIREBASE_MESSAGING_SENDER_ID` ;
- `VITE_FIREBASE_APP_ID` ;
- `VITE_FIREBASE_MEASUREMENT_ID` (si activé).

Les valeurs `VITE_FIREBASE_*` sont des paramètres web publics et non des
credentials Admin. Elles doivent néanmoins rester propres à l’environnement
de production et ne doivent pas être confondues avec l’Emulator Suite.

Point de cohérence à vérifier avant une prochaine synchronisation Render : le
blueprint `render.yaml` contient encore l’URL canonique
`https://fintrace-backend.onrender.com/api`, alors que le service actuellement
observé utilise le sous-domaine `-5scs`. La valeur effective du Dashboard
Render doit rester la référence jusqu’à harmonisation explicite du blueprint.

## C. Application Flutter / Android

- `android/app/google-services.json` cible `fintrace-green-pro` et le package
  `ci.fintrace.green` ; il s’agit de la configuration cliente Firebase
  Android, pas d’un credential Admin.
- `upload-keystore.jks` est conservé localement pour la signature et est
  ignoré par Git via `/upload-keystore.jks`.
- `android/key.properties` est un fichier local de release, ignoré par Git
  via `android/.gitignore` et `/android/key.properties`.
- Les valeurs `keyAlias`, `keyPassword`, `storeFile` et `storePassword` ne
  doivent être documentées que dans le gestionnaire de secrets ou sur le
  poste de release, jamais dans ce dépôt.

Au moment de cette documentation, le keystore local existe mais
`android/key.properties` n’est pas présent dans le checkout ; un opérateur de
release ou la CI doit le fournir de manière éphémère avant un AAB signé.

## Isolation des environnements

Les tests automatisés doivent utiliser `fintrace-green-emulator` avec les
émulateurs Firebase et refuser explicitement `fintrace-green-pro`. La cible de
production ne doit être utilisée que par les services de production et les
builds release configurés, jamais par les tests ou les scripts de seed/reset.

## Contrôles avant publication

1. Vérifier les variables Render sans afficher leurs valeurs.
2. Vérifier le health check backend et l’URL API injectée dans l’Admin.
3. Vérifier que `upload-keystore.jks` et `android/key.properties` sont
   ignorés et absents de l’index Git.
4. Vérifier `git diff --check` et rechercher les secrets avant commit.
5. Produire l’AAB avec les secrets de signature injectés temporairement par la
   CI ou le poste de release ; ne jamais publier un AAB signé debug.
6. Ne déclencher aucun déploiement Firebase, Render ou Play Store sans revue
   humaine et validation des checks CI.
