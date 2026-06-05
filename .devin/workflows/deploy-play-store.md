---
description: Guide de déploiement de l'app Flutter sur le Google Play Store
---

# Déploiement FinTrace Green sur Google Play Store

## Prérequis

- Compte Google Play Console (frais d'inscription : $25 USD une fois)
- App bundle signé (.aab) de l'application Flutter
- Assets Play Store prêts dans `play_store_assets/`

## Étape 1 : Build de l'app en release

```bash
# Générer le keystore (si pas encore fait)
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

# Configurer le signing dans android/key.properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=<chemin/absolu/upload-keystore.jks>

# Build l'app bundle
flutter build appbundle --release
```

// turbo
## Étape 2 : Vérifier le build

```bash
# Vérifier que le fichier existe
ls -lh build/app/outputs/bundle/release/app-release.aab
```

## Étape 3 : Créer la fiche Play Store

1. Aller sur [Google Play Console](https://play.google.com/console)
2. Cliquer "Créer une application"
3. Remplir les informations :
   - **Nom de l'app** : FinTrace Green (déjà dans `play_store_assets/store_listing/title.txt`)
   - **Langue par défaut** : Français
   - **Type** : Application
   - **Gratuit/Payant** : Gratuit

## Étape 4 : Upload des assets

Dans Play Console → Présence sur le Play Store :

| Élément | Fichier requis | Emplacement |
|---------|---------------|-------------|
| Icône | 512x512 PNG | `play_store_assets/icons/ic_launcher_512x512.png` |
| Feature Graphic | 1024x500 PNG | `play_store_assets/feature_graphic/` |
| Screenshots Phone | 1080x1920 min | `play_store_assets/screenshots/phone/` |
| Screenshots Tablet 7" | 1080x1920 min | `play_store_assets/screenshots/tablet_7inch/` |
| Screenshots Tablet 10" | 1080x1920 min | `play_store_assets/screenshots/tablet_10inch/` |
| Short Description | 80 caractères max | `play_store_assets/store_listing/short_description.txt` |
| Full Description | 4000 caractères max | `play_store_assets/store_listing/full_description.txt` |

## Étape 5 : Configuration de l'app

### Classification de contenu
- Répondre au questionnaire de classification
- L'app est destinée aux finances personnelles (PEGI 3+)

### Informations sur l'application
- Email de contact : support@fintrace.ci
- Politique de confidentialité : URL vers le site
- Site web : https://fintrace.ci

### Paramètres de l'app
- **Catégorie** : Finance
- **Tags** : Finance personnelle, Budget, Mobile Money
- **Langues** : Français (par défaut), Anglais

## Étape 6 : Upload du bundle

1. Aller sur **Production** → **Créer une version**
2. Upload le fichier `build/app/outputs/bundle/release/app-release.aab`
3. Ajouter les notes de version depuis `play_store_assets/store_listing/changelog.txt`
4. Enregistrer puis passer à l'examen

## Étape 7 : Soumission pour examen

1. Vérifier que tout est complet :
   - ✅ App bundle uploadé
   - ✅ Store listing complet
   - ✅ Content rating rempli
   - ✅ Privacy policy fournie
   - ✅ Pricing & distribution défini

2. Cliquer **"Passer en examen"**
3. Attendre la validation (généralement 1-3 jours)

## Vérification post-déploiement

```bash
# Vérifier que l'app est live
# Aller sur https://play.google.com/store/apps/details?id=ci.fintrace.green
```

## Commandes rapides

```bash
# Build complet pour Play Store
flutter build appbundle --release --obfuscate --split-debug-info=build/debug_info

# Vérifier la signature
jarsigner -verify -verbose -certs build/app/outputs/bundle/release/app-release.aab
```

## Notes importantes

- Garder le keystore en sécurité (perte = impossible de mettre à jour l'app)
- Sauvegarder `upload-keystore.jks` dans un endroit sûr
- La première publication peut prendre jusqu'à 7 jours
- Les mises à jour suivantes sont généralement approuvées en quelques heures
