# 📖 Manuel Utilisateur - FinTrace Complet

**Version:** 1.0.0-3priorities  
**Date:** 17 Mars 2026  
**Application:** Gestion financière personnelle pour la Côte d'Ivoire

---

## 🎯 Table des Matières

1. [Présentation](#présentation)
2. [Premiers Pas](#premiers-pas)
3. [Tableau de Bord](#tableau-de-bord)
4. [Gestion des Transactions](#gestion-des-transactions)
5. [Notifications et Alertes](#notifications-et-alertes)
6. [Synchronisation Offline](#synchronisation-offline)
7. [Exports et Rapports](#exports-et-rapports)
8. [Paramètres](#paramètres)
9. [Dépannage](#dépannage)

---

## 📱 Présentation

### Qu'est-ce que FinTrace ?

FinTrace est une application mobile de gestion financière personnelle spécialement conçue pour le marché ivoirien. Elle vous permet de :

- ✅ **Centraliser** tous vos comptes financiers
- ✅ **Suivre** vos revenus et dépenses
- ✅ **Planifier** vos budgets
- ✅ **Recevoir** des alertes intelligentes
- ✅ **Exporter** vos rapports financiers

### Fonctionnalités Principales

#### 🏠 **Tableau de Bord**
- Vue d'ensemble de votre situation financière
- Solde en temps réel
- Transactions récentes
- Statistiques rapides

#### 💰 **Transactions**
- Ajout rapide de transactions
- Catégorisation automatique
- Filtres et recherche
- Gestion des comptes multiples

#### 🔔 **Notifications Intelligentes**
- Alertes budget
- Notifications de solde bas
- Rappels de factures
- Alertes transactions importantes

#### 📱 **Mode Offline**
- Ajout de transactions sans connexion
- Synchronisation automatique
- Queue de synchronisation
- Statut de sync en temps réel

#### 📊 **Exports et Rapports**
- Rapports PDF professionnels
- Export CSV pour Excel
- Backup JSON complet
- Partage facile

---

## 🚀 Premiers Pas

### Installation

1. **Téléchargez** l'application depuis le store
2. **Installez** l'application sur votre appareil
3. **Lancez** FinTrace

### Première Connexion

#### Création de Compte
1. Cliquez sur **"S'inscrire"**
2. Entrez votre **adresse email**
3. Choisissez un **mot de passe sécurisé** (8+ caractères, majuscule, chiffre)
4. Confirmez votre mot de passe
5. Cliquez sur **"Créer un compte"**

#### Connexion
1. Entrez votre **email**
2. Entrez votre **mot de passe**
3. Cliquez sur **"Se connecter"**

### Configuration Initiale

Après votre première connexion, l'application vous guidera pour :
- Ajouter votre premier compte
- Configurer vos alertes
- Comprendre l'interface

---

## 🏠 Tableau de Bord

### Vue d'Ensemble

Le tableau de bord est votre page d'accueil qui affiche :

#### 📊 **Carte de Solde**
- Solde total de tous vos comptes
- Couleur dynamique (vert = positif, rouge = négatif)
- Mise à jour en temps réel

#### 📋 **Transactions Récentes**
- Les 5 dernières transactions
- Icônes par catégorie
- Groupage par date
- Couleur par type (revenu/dépense/transfert)

#### 🔔 **Widgets de Statut**
- **SyncStatusWidget** : Affiche les transactions en attente de sync
- **ExportStatusWidget** : Messages d'export/rapports

### Navigation

Le menu inférieur vous donne accès à :
- 🏠 **Accueil** : Tableau de bord
- 💱 **Transactions** : Gestion des transactions
- 📊 **Budget** : Planning budgétaire
- 🤖 **Analyses IA** : Intelligence artificielle
- 👤 **Profil** : Paramètres utilisateur

---

## 💰 Gestion des Transactions

### Ajouter une Transaction

#### Étape 1 : Accéder au formulaire
1. Depuis le tableau de bord, cliquez sur **"+"**
2. Ou depuis l'onglet **Transactions**, cliquez sur **"+"**

#### Étape 2 : Remplir le formulaire
1. **Type** : Choisissez entre Revenu, Dépense ou Transfert
2. **Titre** : Nom de la transaction (ex: "Courses Carrefour")
3. **Description** : Détails optionnels
4. **Montant** : Montant en FCFA
5. **Catégorie** : Nourriture, Transport, etc.
6. **Date** : Date de la transaction
7. **Compte** : Sélectionnez le compte concerné

#### Étape 3 : Sauvegarder
- Cliquez sur **"Créer"** pour une nouvelle transaction
- Cliquez sur **"Mettre à jour"** pour une modification

### Mode Offline

Si vous êtes sans connexion internet :
- Les transactions avec montant > 100k FCFA sont automatiquement ajoutées en mode offline
- Vous verrez le message **"Transaction ajoutée en mode offline! 📱"**
- Le **SyncStatusWidget** apparaîtra dans le tableau de bord
- La synchronisation se fera automatiquement dès le retour de connexion

### Consulter les Transactions

#### Liste Complète
1. Allez dans l'onglet **"Transactions"**
2. Toutes vos transactions s'affichent par date
3. Utilisez les filtres pour affiner votre recherche

#### Actions sur Transactions
- **Tap** sur une transaction pour l'éditer
- **Swipe gauche** pour supprimer
- **Filtres** pour rechercher par période/catégorie

### Catégories Disponibles

#### 🍽️ **Dépenses**
- Nourriture
- Transport
- Divertissement
- Services
- Santé
- Shopping
- Autre

#### 💵 **Revenus**
- Salaire
- Freelance
- Investissement
- Cadeaux
- Autre

---

## 🔔 Notifications et Alertes

### Types d'Alertes

#### 📊 **Alertes Budget**
- 80% du budget atteint : Avertissement
- 90% du budget atteint : Alerte modérée
- 100%+ du budget : Alerte critique

#### 💳 **Alertes Solde Bas**
- Quand votre solde descend en dessous du seuil configuré
- Par défaut : 10,000 FCFA
- Configurable dans les paramètres

#### 💰 **Alertes Transactions**
- Transactions inhabituelles (> seuil configuré)
- Par défaut : 50,000 FCFA
- Configurable dans les paramètres

#### 📱 **Notifications de Sync**
- Confirmation de synchronisation
- Erreurs de synchronisation
- Transactions en attente

### Configuration des Alertes

#### Accès aux Paramètres
1. Allez dans l'onglet **"Profil"**
2. Cherchez **"Paramètres d'Alertes"**

#### Options Configurables
- ✅ Activer/désactiver chaque type d'alerte
- 🎚️ Ajuster les seuils (solde bas, transactions importantes)
- 📅 Fréquence des rappels
- 🔔 Mode de notification

### Test des Notifications

Depuis l'écran d'accueil :
- Cliquez sur l'icône 🔔 (notifications)
- Une notification de test sera envoyée
- Vérifiez que vous la recevez bien

---

## 📱 Synchronisation Offline

### Principe de Fonctionnement

Le mode offline vous permet d'utiliser FinTrace sans connexion internet :

#### 🔄 **Queue de Synchronisation**
- Les transactions sont stockées localement
- Attentent de synchronisation avec le cloud
- Ordre chronologique respecté

#### 📊 **Statut de Sync**
- **Widget visible** si transactions en attente
- **Compteur** du nombre de transactions
- **Bouton** de synchronisation manuelle

### Utilisation Offline

#### Scénario Typique
1. **Vous êtes dans le métro** (pas de 4G/5G)
2. **Vous ajoutez une transaction** de 150,000 FCFA
3. **Message** : "Transaction ajoutée en mode offline! 📱"
4. **Retour chez vous** (connexion WiFi)
5. **Sync automatique** vers le cloud
6. **Widget disparaît** du tableau de bord

#### Sync Manuel
- Si la synchronisation ne se fait pas automatiquement
- Le widget affiche un bouton **"Synchroniser"**
- Cliquez pour lancer manuellement

### Avantages

- ✅ **Jamais de perte de données**
- ✅ **Utilisation partout** (métro, avion, zones rurales)
- ✅ **Continuité de service**
- ✅ **Sécurité des données**

---

## 📊 Exports et Rapports

### Types d'Exports

#### 📄 **Rapport PDF**
- Format professionnel
- Graphiques et statistiques
- Résumé mensuel/annuel
- Idéal pour impression

#### 📈 **Export CSV**
- Compatible Excel/Google Sheets
- Analyse personnalisée
- Import dans d'autres outils
- Traitement de données

#### 💾 **Backup JSON**
- Format de données complet
- Restauration facile
- Migration entre appareils
- Sauvegarde sécurisée

### Procédure d'Export

#### Étape 1 : Accéder à l'Export
1. Allez dans l'onglet **"Transactions"**
2. Cliquez sur l'icône ⬇️ (export) dans la barre supérieure

#### Étape 2 : Choisir le Format
- **PDF** : Pour des rapports imprimables
- **CSV** : Pour des analyses dans Excel
- **JSON** : Pour des sauvegardes complètes

#### Étape 3 : Patienter
- La génération peut prendre quelques secondes
- Un message de succès confirmera la création
- Le fichier est disponible dans votre système

### Contenu des Exports

#### Informations Incluses
- 📅 **Période** : Mois/année sélectionnée
- 💰 **Résumé** : Revenus, dépenses, solde
- 📊 **Détails** : Transaction par transaction
- 📈 **Statistiques** : Par catégorie, par type
- 🏦 **Comptes** : Répartition par compte

### Partage des Fichiers

#### Options de Partage
- 📧 **Email** : Envoyez à votre comptable
- 💬 **WhatsApp** : Partagez avec votre conjoint
- ☁️ **Cloud** : Sauvegardez sur Google Drive/Dropbox
- 📱 **Applications** : Autres apps de partage

---

## ⚙️ Paramètres

### Profil Utilisateur

#### Informations Personnelles
- **Nom complet**
- **Adresse email**
- **Photo de profil**
- **Numéro de téléphone**

#### Sécurité
- **Changement de mot de passe**
- **Authentification à deux facteurs**
- **Sessions actives**

### Paramètres d'Alertes

#### Configuration Détaillée
- ✅ **Alertes budget** : Activer/désactiver
- 💰 **Seuil solde bas** : 1,000 - 100,000 FCFA
- 💸 **Seuil transactions** : 10,000 - 500,000 FCFA
- 📱 **Notifications sync** : Activer/désactiver
- ⏰ **Rappels factures** : Activer/désactiver

### Préférences

#### Apparence
- 🌓 **Thème** : Clair/Sombre/Automatique
- 🌍 **Langue** : Français/Anglais
- 💱 **Devise** : FCFA par défaut

#### Comptes
- 🏦 **Comptes bancaires**
- 💳 **Comptes Mobile Money**
- 💰 **Comptes espèces**
- 📊 **Compte par défaut**

### Avancé

#### Données
- 📤 **Export complet**
- 📥 **Import/Restore**
- 🗑️ **Suppression compte**
- 📊 **Statistiques d'utilisation**

---

## 🐛 Dépannage

### Problèmes Courants

#### 🔔 **Notifications ne fonctionnent pas**

**Causes possibles :**
- Permissions non accordées
- Mode avion activé
- Notifications désactivées dans les paramètres système

**Solutions :**
1. Vérifiez les permissions de l'application
2. Activez les notifications dans les paramètres de votre téléphone
3. Redémarrez l'application

#### 📱 **Synchronisation ne fonctionne pas**

**Causes possibles :**
- Pas de connexion internet
- Serveur Firebase indisponible
- Erreur dans les données

**Solutions :**
1. Vérifiez votre connexion (WiFi/4G)
2. Essayez la synchronisation manuelle
3. Redémarrez l'application
4. Contactez le support si le problème persiste

#### 📊 **Export ne génère pas**

**Causes possibles :**
- Pas de transactions à exporter
- Erreur de formatage
- Espace de stockage insuffisant

**Solutions :**
1. Vérifiez que vous avez des transactions
2. Libérez de l'espace de stockage
3. Essayez un autre format d'export

#### 🔐 **Problèmes de connexion**

**Causes possibles :**
- Mot de passe oublié
- Compte désactivé
- Erreur email/mot de passe

**Solutions :**
1. Utilisez "Mot de passe oublié"
2. Vérifiez que l'email est correct
3. Contactez le support pour réactiver votre compte

### Messages d'Erreur

#### 🔴 **"Email déjà utilisé"**
- Cet email est déjà associé à un compte
- Utilisez "Mot de passe oublié" si c'est votre compte

#### 🔴 **"Mot de passe faible"**
- Minimum 8 caractères
- Au moins une majuscule
- Au moins un chiffre

#### 🔴 **"Erreur de connexion"**
- Vérifiez votre connexion internet
- Essayez de vous reconnecter
- Contactez le support si persistant

#### 🟡 **"Transaction en attente de sync"**
- Normal en mode offline
- Synchronisera automatiquement
- Pas d'action requise

### Support Technique

#### 📞 **Contacter le Support**
- **Email** : support@fintrace.ci
- **Téléphone** : +225 27 00 00 00 00
- **WhatsApp** : +225 07 00 00 00 00

#### 📝 **Signaler un Bug**
1. Allez dans **Profil > Aide > Signaler un bug**
2. Décrivez le problème en détail
3. Joignez une capture d'écran si possible
4. Nous vous répondrons sous 24h

#### 💡 **Suggestions**
Vos suggestions nous aident à améliorer FinTrace :
- **Profil > Aide > Suggestion**
- **Email** : suggestions@fintrace.ci
- **Réseaux sociaux** : @FinTraceCI

---

## 📈 Conseils d'Utilisation

### 💰 **Gestion Efficace**

#### Catégorisez systématiquement
- Prenez l'habitude de choisir la bonne catégorie
- Cela vous aidera dans vos analyses futures

#### Ajoutez les transactions rapidement
- Ne laissez pas les transactions s'accumuler
- Une transaction par jour prend 30 secondes

#### Consultez régulièrement votre tableau de bord
- Une fois par jour pour les utilisateurs actifs
- Une fois par semaine pour les utilisateurs modérés

### 📊 **Analyse de vos Finances**

#### Identifiez les tendances
- Comparez vos dépenses mois par mois
- Repérez les catégories où vous dépensez le plus

#### Fixez-vous des objectifs
- Budget mensuel par catégorie
- Objectif d'épargne
- Réduction des dépenses superflues

#### Utilisez les exports
- Exportez en PDF pour vos archives
- Exportez en CSV pour des analyses approfondies
- Faites des backups JSON réguliers

### 🔔 **Maximisez les Alertes**

#### Configurez des seuils réalistes
- Solde bas : 10% de votre revenu mensuel
- Transactions importantes : 20% de votre revenu mensuel

#### Réagissez rapidement aux alertes
- Ne ignorez pas les alertes budget
- Vérifiez les transactions inhabituelles

---

## 🎯 Conclusion

FinTrace est votre partenaire financier personnel. Avec ses fonctionnalités complètes et son interface intuitive, il vous aide à :

- 💰 **Maîtriser** vos finances
- 📊 **Analyser** vos habitudes de dépenses
- 🔔 **Recevoir** des alertes pertinentes
- 📱 **Utiliser** l'application partout
- 📈 **Atteindre** vos objectifs financiers

N'hésitez pas à explorer toutes les fonctionnalités et à nous contacter pour toute question.

---

**FinTrace** - *Votre finance, simplifiée* 💰🇨🇮

---

*Manuel créé le 17 Mars 2026*  
*Version 1.0.0-3priorities*  
*Dernière mise à jour : 17 Mars 2026*
