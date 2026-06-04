# Étude: Méthodes Alternatives de Récupération de Données Mobile Money sans API Officielles

## 📋 Contexte

Cette étude analyse les méthodes alternatives pour récupérer les données (transactions, soldes) des opérateurs Mobile Money (Orange Money, MTN, Moov, Wave) en Côte d'Ivoire sans utiliser les API officielles.

---

## 🚫 Problème des API Officielles

### Barrières principales:
- **Accès restreint**: Les API officielles sont réservées aux partenaires commerciaux
- **Coûts élevés**: Frais d'intégration et commissions élevées
- **Processus long**: Délais d'approbation de plusieurs mois
- **Exigences légales**: Conformité réglementaire complexe

---

## 🔍 Méthodes Alternatives Étudiées

### 1. **USSD (Unstructured Supplementary Service Data)**

#### 📱 Principe
Utilisation des codes USSD pour interagir avec les systèmes Mobile Money via l'interface SIM.

#### ✅ Avantages
- **Accès universel**: Fonctionne sur tous les téléphones mobiles
- **Sans internet**: Indépendant de la connexion internet
- **Direct**: Accès natif aux systèmes opérateurs
- **Gratuit**: Aucun coût d'intégration

#### ❌ Limitations
- **Interface limitée**: Menu textuel uniquement
- **Lent**: Processus manuel pour chaque requête
- **Non automatisable**: Difficile à automatiser légalement
- **Risques légaux**: Violation potentielle des TOS

#### 📋 Codes USSD (Côte d'Ivoire)
- **Orange Money**: `#144#`
- **MTN Mobile Money**: `#217#`
- **Moov Money**: `#155#`
- **Wave**: Pas de code USSD (application uniquement)

#### 🛠️ Implémentation Technique
```dart
// Exemple théorique (non implémenté pour éviter les problèmes légaux)
Future<void> checkBalanceViaUSSD(String phoneNumber) async {
  // NOTE: Cette méthode n'est PAS implémentée
  // pour des raisons légales et éthiques
}
```

---

### 2. **Screen Scraping / OCR**

#### 📱 Principe
Capture d'écran de l'application Mobile Money et extraction des données via OCR.

#### ✅ Avantages
- **Accès visuel**: Récupération des données affichées
- **Flexible**: Peut s'adapter à différentes interfaces
- **Possible sans API**: Utilise l'interface utilisateur

#### ❌ Limitations
- **Légalité douteuse**: Violation potentielle des TOS
- **Instable**: Changements d'UI brisent le scraping
- **Lent**: Processus manuel ou semi-automatique
- **Qualité variable**: OCR peut être imprécis

#### 🛠️ Outils
- **Tesseract OCR**: Reconnaissance de texte
- **Appium**: Automatisation mobile
- **ML Kit**: Vision Firebase pour OCR

#### ⚠️ Risques Légaux
- Violation des conditions d'utilisation
- Poursuites judiciaires possibles
- Blocage du compte utilisateur

---

### 3. **SMS Parsing**

#### 📱 Principe
Analyse des SMS de notification des opérateurs pour extraire les transactions.

#### ✅ Avantages
- **Légal**: Utilisation des notifications envoyées à l'utilisateur
- **Passif**: Pas de requêtes actives aux serveurs
- **Fiable**: Notifications officielles de l'opérateur
- **Automatisable**: Peut être automatisé avec permissions

#### ❌ Limitations
- **Dépend des notifications**: L'utilisateur doit activer les SMS
- **Format variable**: Différent selon les opérateurs
- **Historique limité**: Seulement les transactions récentes
- **Permissions requises**: Accès aux SMS

#### 📋 Formats SMS Typiques
```
Orange: "Orange Money: Vous avez reçu 50000 FCFA de..."
MTN: "MTN Mobile Money: Credit of 50000 XOF from..."
Moov: "Moov Money: Reception 50000 FCFA de..."
Wave: "Wave: You received 50,000 XOF from..."
```

#### 🛠️ Implémentation Recommandée
```dart
// Implémentation légale via SMS Listener
import 'package:sms/sms.dart';

class SmsTransactionParser {
  static TransactionModel? parseSms(String smsBody) {
    // Orange Money pattern
    if (smsBody.contains('Orange Money')) {
      return _parseOrangeSms(smsBody);
    }
    // MTN pattern
    else if (smsBody.contains('MTN Mobile Money')) {
      return _parseMtnSms(smsBody);
    }
    // Autres opérateurs...
    return null;
  }
  
  static TransactionModel? _parseOrangeSms(String sms) {
    // Extraction via regex
    final amountRegex = RegExp(r'(\d+(?:\.\d+)?)\s*FCFA');
    final match = amountRegex.firstMatch(sms);
    
    if (match != null) {
      final amount = double.parse(match.group(1)!);
      return TransactionModel(
        amount: amount,
        type: sms.contains('reçu') ? 'credit' : 'debit',
        source: 'Orange Money',
        date: DateTime.now(),
      );
    }
    return null;
  }
}
```

#### 📱 Permissions Android
```xml
<uses-permission android:name="android.permission.RECEIVE_SMS" />
<uses-permission android:name="android.permission.READ_SMS" />
```

---

### 4. **Notification Listener**

#### 📱 Principe
Utilisation du NotificationListenerService pour capturer les notifications des applications Mobile Money.

#### ✅ Avantages
- **Non intrusif**: Ne modifie pas les applications
- **Temps réel**: Capture immédiate des notifications
- **Légal**: Utilise le système de notification Android
- **Multi-applications**: Fonctionne avec plusieurs apps

#### ❌ Limitations
- **Permission spéciale**: Nécessite l'accès aux notifications
- **Dépend de l'utilisateur**: Doit être activé manuellement
- **Format variable**: Différent selon les apps
- **Android uniquement**: Pas disponible sur iOS

#### 🛠️ Implémentation
```dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class MobileMoneyNotificationListener {
  void startListening() {
    // Écoute des notifications
    FlutterLocalNotificationsPlugin().initialize(
      InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _processNotification(response.payload);
      },
    );
  }
  
  void _processNotification(String? payload) {
    if (payload != null) {
      // Parser la notification
      final transaction = _parseNotification(payload);
      if (transaction != null) {
        // Sauvegarder dans Firestore
        _saveTransaction(transaction);
      }
    }
  }
}
```

---

### 5. **Web Scraping (Dashboard Web)**

#### 📱 Principe
Connexion au tableau de bord web des opérateurs pour récupérer les données.

#### ✅ Avantages
- **Accès complet**: Historique complet des transactions
- **Format structuré**: Données bien organisées
- **Automatisable**: Scripts de scraping possibles

#### ❌ Limitations
- **Très illégal**: Violation claire des TOS
- **Risques élevés**: Blocage IP, poursuites
- **Authentification requise**: Mots de passe utilisateur
- **Instable**: Changements de UI fréquents

#### ⚠️ AVERTISSEMENT LÉGAL
Cette méthode est **fortement déconseillée** et peut entraîner:
- Poursuites judiciaires
- Blocage permanent du compte
- Sanctions réglementaires

---

## 📊 Comparatif des Méthodes

| Méthode | Légalité | Fiabilité | Automatisation | Complexité | Recommandation |
|---------|----------|-----------|----------------|------------|----------------|
| USSD | ⚠️ Risque | ⭐⭐⭐ | ❌ Difficile | ⭐⭐ | ❌ Non |
| Screen Scraping | ❌ Illégal | ⭐⭐ | ⚠️ Partiel | ⭐⭐⭐ | ❌ Non |
| **SMS Parsing** | ✅ Légal | ⭐⭐⭐⭐ | ✅ Oui | ⭐⭐ | ✅ **OUI** |
| **Notification Listener** | ✅ Légal | ⭐⭐⭐⭐ | ✅ Oui | ⭐⭐⭐ | ✅ **OUI** |
| Web Scraping | ❌ Illégal | ⭐⭐ | ⚠️ Partiel | ⭐⭐⭐⭐ | ❌ Non |

---

## ✅ Recommandations

### Méthode Recommandée: SMS Parsing

#### Pourquoi?
- ✅ **Légal**: Utilisation des notifications officielles
- ✅ **Fiable**: Données vérifiées par l'opérateur
- ✅ **Automatisable**: Peut fonctionner en arrière-plan
- ✅ **Multi-opérateur**: Fonctionne avec tous les opérateurs

#### Implémentation
1. Demander la permission `READ_SMS` à l'utilisateur
2. Parser les SMS des opérateurs Mobile Money
3. Extraire les transactions et soldes
4. Synchroniser avec Firestore

### Méthode Alternative: Notification Listener

#### Pourquoi?
- ✅ **Légal**: Utilisation du système Android
- ✅ **Temps réel**: Capture immédiate
- ✅ **Non intrusif**: Ne modifie pas les apps

#### Implémentation
1. Demander la permission `BIND_NOTIFICATION_LISTENER_SERVICE`
2. Écouter les notifications des apps Mobile Money
3. Parser et synchroniser les données

---

## 🚫 Méthodes à Éviter

### USSD Automatisé
- Violation potentielle des TOS
- Difficile à automatiser légalement
- Expérience utilisateur dégradée

### Screen Scraping
- Illégal dans la plupart des juridictions
- Risques de poursuites
- Instable et difficile à maintenir

### Web Scraping
- Violation claire des TOS
- Risques légaux élevés
- Peut entraîner des blocages

---

## 📝 Conclusion

### Meilleure Approche
**Combiner SMS Parsing + Notification Listener** pour une couverture maximale tout en restant légal.

### Avantages
- ✅ Légal et conforme aux réglementations
- ✅ Couverture multi-opérateur
- ✅ Automatisation possible
- ✅ Fiabilité élevée
- ✅ Expérience utilisateur optimale

### Limitations Acceptables
- Dépend des permissions utilisateur
- Historique limité aux SMS/notifications
- Nécessite une configuration initiale

---

## 🛠️ Prochaines Étapes

1. **Implémenter SMS Parser** pour les 4 opérateurs
2. **Implémenter Notification Listener** comme backup
3. **Tester sur différents appareils** et opérateurs
4. **Documenter les formats SMS** pour chaque opérateur
5. **Créer une UI de configuration** pour les utilisateurs

---

**📅 Date**: 28 Avril 2026  
**👤 Auteur**: FinTrace Green Team  
**📧 Contact**: tech@fintrace.green
