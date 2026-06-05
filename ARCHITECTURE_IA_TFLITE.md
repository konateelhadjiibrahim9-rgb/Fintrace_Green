# 🤖 ARCHITECTURE - Système de Recommandations IA (TensorFlow Lite)

**Version** : 1.0.0  
**Date** : 5 Juin 2026  
**Projet** : FinTrace Green  
**Service** : TensorFlow Lite (TFLite)

---

## 📊 VUE D'ENSEMBLE

```
┌─────────────────────────────────────────────────────────────────┐
│              ARCHITECTURE SYSTÈME IA TFLite                     │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   Flutter    │    │   TFLite     │    │   Firestore  │     │
│  │   Client     │───►│   Models     │───►│   users      │     │
│  │              │    │              │    │   esgScore   │     │
│  │  Transaction │    │  Classifier  │    │   advice     │     │
│  │  Data        │    │  Predictor   │    │   history    │     │
│  └──────────────┘    └──────────────┘    └──────────────┘     │
│         │                  │                  │                │
│         │                  │                  │                │
│         ▼                  ▼                  ▼                │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   Pipeline   │    │   Models     │    │   Service    │     │
│  │  Processing │    │   .tflite    │    │  Recommendation│     │
│  │  Category    │    │   Files      │    │  Generator   │     │
│  │  + Amount    │    │              │    │              │     │
│  └──────────────┘    └──────────────┘    └──────────────┘     │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🏗️ STRUCTURE DU SYSTÈME

### 1. Pipeline de Traitement des Données

**Fichier** : `lib/ai/services/transaction_pipeline.dart`

**Responsabilités** :
- Normalisation des données transactionnelles
- Encodage des catégories
- Préparation pour l'inférence TFLite
- Calcul des métriques ESG

**Étapes** :
```
1. Récupération transaction brute
2. Normalisation montant (log scale)
3. Encodage catégorie (one-hot)
4. Génération vecteur d'entrée
5. Inférence TFLite
6. Post-traitement résultats
```

### 2. Modèles TFLite

**Fichiers** :
- `assets/models/transaction_classifier.tflite` - Classification transactions
- `assets/models/esg_predictor.tflite` - Prédiction score ESG
- `assets/models/recommendation_generator.tflite` - Génération conseils

**Formats** :
- Input : Tensor de forme [1, N] (N features)
- Output : Tensor de forme [1, M] (M classes/scores)

### 3. Service IA

**Fichier** : `lib/ai/services/ai_recommendation_service.dart`

**Responsabilités** :
- Chargement des modèles TFLite
- Exécution de l'inférence
- Génération des recommandations
- Mise à jour du score ESG utilisateur

**Méthodes** :
```dart
class AiRecommendationService {
  // Initialiser les modèles TFLite
  Future<void> initialize();
  
  // Classifier une transaction
  Future<String> classifyTransaction(Transaction transaction);
  
  // Calculer le score ESG
  Future<double> calculateEsgScore(List<Transaction> transactions);
  
  // Générer des recommandations
  Future<List<String>> generateRecommendations(double esgScore);
  
  // Mettre à jour le score ESG utilisateur
  Future<void> updateUserEsgScore(String userId, double score);
}
```

### 4. Firestore

**Collection** : `users`

**Champs** :
```javascript
{
  id: string,
  esgScore: {
    total: number,
    carbon: number,
    social: number,
    governance: number
  },
  esgAdvice: [
    {
      date: timestamp,
      score: number,
      advice: string,
      category: string
    }
  ]
}
```

---

## 📋 PIPELINE D'ANALYSE

### 1. Classification des Transactions

**Input** : Transaction (catégorie, montant, description)

**Processus** :
```
1. Extraire features (catégorie, montant)
2. Normaliser montant : log(montant + 1)
3. Encoder catégorie : one-hot encoding
4. Concaténer features
5. Inférence modèle classifier
6. Retourner catégorie prédite
```

**Output** : Catégorie ESG (transport, alimentation, énergie, etc.)

### 2. Calcul Score ESG

**Input** : Liste des transactions (30 derniers jours)

**Processus** :
```
1. Filtrer transactions récentes (30 jours)
2. Calculer impact par catégorie
3. Pondérer par type de dépense
4. Inférence modèle ESG predictor
5. Normaliser score (0-100)
```

**Output** : Score ESG (0-100)

### 3. Génération Recommandations

**Input** : Score ESG, historique transactions

**Processus** :
```
1. Analyser score ESG
2. Identifier catégories à améliorer
3. Sélectionner conseils appropriés
4. Personnaliser selon historique
5. Générer recommandations
```

**Output** : Liste de conseils personnalisés

---

## 🔧 CONFIGURATION

### Flutter

**Dépendances** :
```yaml
dependencies:
  tflite_flutter: ^0.10.4
  tflite_flutter_helper: ^0.3.0
```

**Configuration** :
```dart
import 'package:tflite_flutter/tflite_flutter.dart';

final classifier = await Tflite.loadModel(
  model: 'assets/models/transaction_classifier.tflite',
  labels: 'assets/models/labels.txt',
);
```

### Modèles TFLite

**Structure** :
```
assets/models/
├── transaction_classifier.tflite
├── transaction_classifier_labels.txt
├── esg_predictor.tflite
├── esg_predictor_labels.txt
├── recommendation_generator.tflite
└── recommendation_generator_labels.txt
```

---

## 📊 MÉTRIQUES ESG

### 1. Score Carbone

**Calcul** : Basé sur les catégories de dépenses
- Transport : Impact élevé
- Alimentation : Impact moyen
- Énergie : Impact variable
- Shopping : Impact moyen

### 2. Score Social

**Calcul** : Basé sur les habitudes de consommation
- Achats locaux : Score positif
- Produits éthiques : Score positif
- Épargne : Score positif

### 3. Score Gouvernance

**Calcul** : Basé sur la gestion financière
- Budget respecté : Score positif
- Épargne régulière : Score positif
- Dettes limitées : Score positif

---

## 🔄 FLUX DE DONNÉES

### Classification Transaction

```
1. Utilisateur ajoute transaction
2. Pipeline normalise les données
3. Modèle TFLite classifie
4. Catégorie ESG assignée
5. Impact carbone calculé
6. Score ESG mis à jour
```

### Génération Recommandations

```
1. Score ESG calculé
2. Modèle TFLite génère conseils
3. Conseils personnalisés
4. Stockés dans Firestore
5. Notification push envoyée
```

---

## 📝 CONSEILS ESG

### Transport
- "Privilégiez les transports en commun pour réduire votre empreinte carbone"
- "Covoiturage : partagez vos trajets pour réduire les émissions"
- "Vélo : un mode de transport écologique et économique"

### Alimentation
- "Achetez des produits locaux et de saison"
- "Réduisez le gaspillage alimentaire en planifiant vos repas"
- "Privilégiez les produits bio et équitables"

### Énergie
- "Éteignez les appareils en veille pour économiser l'électricité"
- "Utilisez des ampoules LED pour réduire votre consommation"
- "Optimisez votre chauffage/climatisation"

### Shopping
- "Privilégiez les produits durables et réparables"
- "Achetez d'occasion quand c'est possible"
- "Évitez le suremballage"

---

## 🛡️ PERFORMANCE

**Optimisations** :
- Chargement différé des modèles
- Cache des résultats d'inférence
- Batch processing pour classifications multiples
- Quantification des modèles (int8)

**Métriques** :
- Latence inférence : < 100ms
- Taille modèle : < 5MB
- Précision classification : > 85%

---

## 📝 NEXT STEPS

1. ✅ Architecture définie
2. ⏳ Entraînement modèles TFLite
3. ⏳ Intégration pipeline Flutter
4. ⏳ Tests et validation
5. ⏳ Documentation utilisateur

---

**Statut** : 🟢 Architecture en place, prête pour implémentation
