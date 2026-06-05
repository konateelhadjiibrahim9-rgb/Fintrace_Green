# 📄 ARCHITECTURE - Système Export Rapports PDF

**Version** : 1.0.0  
**Date** : 5 Juin 2026  
**Projet** : FinTrace Green  
**Service** : Génération de documents PDF

---

## 📊 VUE D'ENSEMBLE

```
┌─────────────────────────────────────────────────────────────────┐
│              ARCHITECTURE EXPORT RAPPORTS PDF                     │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   Flutter    │    │   PDF        │    │   Firebase   │     │
│  │   Client     │───►│   Generator  │───►│   Storage    │     │
│  │              │    │              │    │              │     │
│  │  User Data   │    │  Templates   │    │  PDF Files   │     │
│  │  Selection   │    │  Rendering   │    │  URLs        │     │
│  └──────────────┘    └──────────────┘    └──────────────┘     │
│         │                  │                  │                │
│         │                  │                  │                │
│         ▼                  ▼                  ▼                │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐     │
│  │   UI         │    │   Models     │    │   Service    │     │
│  │  Profil/     │    │   Report     │    │  Download    │     │
│  │  Rapports    │    │   Templates  │    │  Share       │     │
│  └──────────────┘    └──────────────┘    └──────────────┘     │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🏗️ STRUCTURE DU SYSTÈME

### 1. Service de Génération PDF

**Fichier** : `lib/data/services/pdf_generation_service.dart`

**Responsabilités** :
- Génération de documents PDF
- Application de templates
- Insertion de données utilisateur
- Génération de graphiques
- Export et stockage

**Méthodes** :
```dart
class PdfGenerationService {
  // Générer un relevé mensuel
  Future<String> generateMonthlyReport(String userId, DateTime month);
  
  // Générer un bilan carbone
  Future<String> generateCarbonReport(String userId, DateTime startDate, DateTime endDate);
  
  // Générer un rapport ESG complet
  Future<String> generateEsgReport(String userId);
  
  // Télécharger un PDF
  Future<void> downloadPdf(String pdfUrl);
  
  // Partager un PDF
  Future<void> sharePdf(String pdfUrl);
}
```

### 2. Templates de Rapports

**Fichiers** :
- `lib/data/models/pdf_templates/monthly_report_template.dart`
- `lib/data/models/pdf_templates/carbon_report_template.dart`
- `lib/data/models/pdf_templates/esg_report_template.dart`

**Structure** :
```dart
class MonthlyReportTemplate {
  // En-tête
  String title;
  String subtitle;
  DateTime dateRange;
  
  // Sections
  List<TransactionData> transactions;
  BudgetSummary budgetSummary;
  CategoryBreakdown categoryBreakdown;
  TrendsAnalysis trends;
  
  // Pied de page
  String footer;
}
```

### 3. Firebase Storage

**Bucket** : `fintracegreen.appspot.com`

**Structure** :
```
reports/
├── {userId}/
│   ├── monthly/
│   │   ├── 2026-06.pdf
│   │   ├── 2026-05.pdf
│   │   └── ...
│   ├── carbon/
│   │   ├── 2026-Q1.pdf
│   │   ├── 2026-Q2.pdf
│   │   └── ...
│   └── esg/
│       ├── 2026-06.pdf
│       └── ...
```

### 4. UI Flutter

**Fichier** : `lib/presentation/screens/reports_screen.dart`

**Responsabilités** :
- Liste des rapports disponibles
- Sélection du type de rapport
- Prévisualisation
- Téléchargement
- Partage

---

## 📋 TYPES DE RAPPORTS

### 1. Relevé Mensuel

**Contenu** :
- Résumé des transactions du mois
- Analyse par catégorie
- Comparaison avec le mois précédent
- Budget vs Dépenses réelles
- Graphiques d'évolution

**Sections** :
```
1. En-tête (logo, titre, période)
2. Résumé financier (total dépenses, revenus, solde)
3. Transactions détaillées (tableau)
4. Analyse par catégorie (graphique camembert)
5. Budget vs Réel (graphique barres)
6. Tendances (graphique ligne)
7. Conseils personnalisés
8. Pied de page (date, signature)
```

### 2. Bilan Carbone

**Contenu** :
- Score carbone global
- Impact par catégorie
- Comparaison avec moyenne
- Objectifs de réduction
- Recommandations

**Sections** :
```
1. En-tête
2. Score carbone (jauge)
3. Impact par catégorie (graphique)
4. Évolution temporelle (graphique ligne)
5. Comparaison moyenne (barres)
6. Objectifs (progression)
7. Recommandations détaillées
8. Pied de page
```

### 3. Rapport ESG Complet

**Contenu** :
- Score ESG global
- Scores détaillés (Carbone, Social, Gouvernance)
- Analyse par dimension
- Historique d'évolution
- Recommandations par dimension

**Sections** :
```
1. En-tête
2. Score ESG global (jauge)
3. Scores détaillés (3 jauges)
4. Analyse Carbone
5. Analyse Social
6. Analyse Gouvernance
7. Historique d'évolution
8. Recommandations par dimension
9. Pied de page
```

---

## 🔧 CONFIGURATION

### Flutter

**Dépendances** :
```yaml
dependencies:
  pdf: ^3.10.7
  printing: ^5.11.1
  flutter_pdfview: ^1.3.2
  path_provider: ^2.1.2
  share_plus: ^7.2.1
```

**Configuration** :
```dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';

final pdf = pw.Document();
pdf.addPage(pw.Page(
  build: (pw.Context context) {
    return pw.Center(
      child: pw.Text('Hello World'),
    );
  },
));
```

### Firebase Storage

**Configuration** :
```dart
import 'package:firebase_storage/firebase_storage.dart';

final storage = FirebaseStorage.instance;
final ref = storage.ref().child('reports/$userId/monthly/$filename.pdf');
await ref.putFile(pdfFile);
final url = await ref.getDownloadURL();
```

---

## 🔄 FLUX DE DONNÉES

### Génération Relevé Mensuel

```
1. Utilisateur sélectionne mois
2. Service récupère transactions du mois
3. Service génère PDF avec template
4. PDF stocké dans Firebase Storage
5. URL de téléchargement générée
6. UI affiche lien de téléchargement
7. Utilisateur télécharge/partage
```

### Génération Bilan Carbone

```
1. Utilisateur sélectionne période
2. Service calcule score carbone
3. Service génère PDF avec template
4. PDF stocké dans Firebase Storage
5. URL de téléchargement générée
6. UI affiche lien de téléchargement
7. Utilisateur télécharge/partage
```

---

## 📊 ÉLÉMENTS VISUELS

### Graphiques

**Types** :
- Camembert (répartition par catégorie)
- Barres (budget vs réel)
- Ligne (évolution temporelle)
- Jauge (score ESG)

**Bibliothèque** : `fl_chart` ou `pdf` intégré

### Tableaux

**Colonnes** :
- Date
- Description
- Catégorie
- Montant
- Impact ESG

### Mise en page

**Styles** :
- Police : Roboto
- Couleurs : Palette FinTrace (vert, bleu, blanc)
- Marges : Standard A4
- Orientation : Portrait

---

## 🛡️ SÉCURITÉ

**Mesures** :
- URLs signées avec expiration
- Accès restreint par userId
- Logs des téléchargements
- Rate limiting par utilisateur
- Validation des permissions

---

## 📝 NEXT STEPS

1. ✅ Architecture définie
2. ⏳ Implémentation service PDF
3. ⏳ Création templates
4. ⏳ Intégration UI
5. ⏳ Tests et validation
6. ⏳ Documentation utilisateur

---

**Statut** : 🟢 Architecture en place, prête pour implémentation
