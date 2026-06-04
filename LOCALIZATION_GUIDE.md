# Guide de Localisation et Devise

Ce guide explique comment utiliser le système de localisation (traductions) et de formatage de devise dans l'application FinTrace.

## 📚 Table des matières

1. [Changement de langue](#changement-de-langue)
2. [Changement de devise](#changement-de-devise)
3. [Utilisation des traductions](#utilisation-des-traductions)
4. [Formatage des montants](#formatage-des-montants)

---

## 🌍 Changement de langue

### Langues disponibles
- **Français (fr)** 🇫🇷
- **English (en)** 🇬🇧

### Comment changer la langue

1. **Via l'interface utilisateur** :
   - Allez dans **Profil** → **Paramètres** → **Langue**
   - Sélectionnez la langue souhaitée
   - L'application se met à jour automatiquement

2. **Programmatiquement** :
```dart
// Dans un ConsumerWidget
await ref.read(userPreferencesNotifierProvider.notifier).updateLanguage('en');
```

### Récupérer la langue actuelle
```dart
// Dans un ConsumerWidget
final language = ref.watch(languageProvider); // 'fr' ou 'en'
```

---

## 💰 Changement de devise

### Devises disponibles
- **FCFA (XOF)** - Franc CFA (0 décimales)
- **Euro (EUR)** - € (2 décimales)
- **US Dollar (USD)** - $ (2 décimales)

### Comment changer la devise

1. **Via l'interface utilisateur** :
   - Allez dans **Profil** → **Paramètres** → **Devise**
   - Sélectionnez la devise souhaitée
   - Tous les montants sont reformatés automatiquement

2. **Programmatiquement** :
```dart
// Dans un ConsumerWidget
await ref.read(userPreferencesNotifierProvider.notifier).updateCurrency('EUR');
```

### Récupérer la devise actuelle
```dart
// Dans un ConsumerWidget
final currency = ref.watch(currencyProvider); // 'XOF', 'EUR', ou 'USD'
```

---

## 🔤 Utilisation des traductions

### Méthode 1 : Extension de contexte (recommandée)
```dart
// Dans un Widget avec BuildContext
Text(context.tr('home')); // Affiche "Accueil" en FR, "Home" en EN
Text(context.tr('balance')); // Affiche "Solde" en FR, "Balance" en EN
```

### Méthode 2 : Provider AppLocalizations
```dart
// Dans un ConsumerWidget
Widget build(BuildContext context, WidgetRef ref) {
  final l10n = ref.watch(appLocalizationsProvider);
  
  return Column(
    children: [
      Text(l10n.home),
      Text(l10n.transactions),
      Text(l10n.budget),
      Text(l10n.profile),
    ],
  );
}
```

### Méthode 3 : Service direct
```dart
import 'package:fin_trace/core/services/localization_service.dart';

final text = LocalizationService.translate('welcome', 'fr'); // "Bienvenue"
final text2 = LocalizationService.translate('welcome', 'en'); // "Welcome"
```

### Clés de traduction disponibles

#### Navigation
- `home`, `transactions`, `budget`, `ai_analytics`, `profile`

#### Dashboard
- `welcome`, `balance`, `income`, `expenses`, `recent_transactions`, `budget_overview`

#### Actions communes
- `save`, `cancel`, `delete`, `edit`, `confirm`, `close`
- `yes`, `no`, `ok`
- `loading`, `error`, `success`, `warning`, `info`

#### Catégories
- `food`, `transport`, `entertainment`, `shopping_cat`, `health`, `services`, `other`

*Voir `lib/core/services/localization_service.dart` pour la liste complète*

---

## 💵 Formatage des montants

### Méthode 1 : Extension sur double (recommandée)
```dart
import 'package:fin_trace/core/utils/currency_formatter.dart';

double amount = 15000.0;

// Format complet
String formatted = amount.formatCurrency('XOF'); // "15 000 FCFA"
String formatted2 = amount.formatCurrency('EUR'); // "15 000,00 €"
String formatted3 = amount.formatCurrency('USD'); // "$15,000.00"

// Format compact (pour les grands nombres)
String compact = amount.formatCurrencyCompact('XOF'); // "15K FCFA"
```

### Méthode 2 : Provider CurrencyFormatter
```dart
// Dans un ConsumerWidget
Widget build(BuildContext context, WidgetRef ref) {
  final formatter = ref.watch(currencyFormatterProvider);
  final amount = 25000.0;
  
  return Column(
    children: [
      Text(formatter.format(amount)), // Utilise la devise de l'utilisateur
      Text(formatter.formatCompact(amount)), // Version compacte
      Text('Symbole: ${formatter.symbol}'), // FCFA, €, ou $
      Text('Nom: ${formatter.name}'), // Franc CFA, Euro, ou US Dollar
    ],
  );
}
```

### Méthode 3 : Service direct
```dart
import 'package:fin_trace/core/services/currency_service.dart';

// Formatage
String formatted = CurrencyService.formatAmount(10000, 'XOF'); // "10 000 FCFA"
String compact = CurrencyService.formatAmountCompact(1500000, 'EUR'); // "1,5M €"

// Informations sur la devise
String symbol = CurrencyService.getCurrencySymbol('USD'); // "$"
String name = CurrencyService.getCurrencyName('EUR'); // "Euro"
List<String> all = CurrencyService.getAvailableCurrencies(); // ['XOF', 'EUR', 'USD']
```

---

## 📝 Exemples complets

### Exemple 1 : Afficher le solde avec traduction et devise
```dart
class BalanceWidget extends ConsumerWidget {
  final double balance;
  
  const BalanceWidget({required this.balance});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(appLocalizationsProvider);
    final formatter = ref.watch(currencyFormatterProvider);
    
    return Card(
      child: Column(
        children: [
          Text(l10n.balance), // "Solde" ou "Balance"
          Text(
            formatter.format(balance),
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
```

### Exemple 2 : Liste de transactions multilingue
```dart
class TransactionList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(appLocalizationsProvider);
    final formatter = ref.watch(currencyFormatterProvider);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.recentTransactions,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        ListView.builder(
          itemBuilder: (context, index) {
            final transaction = transactions[index];
            return ListTile(
              title: Text(transaction.description),
              subtitle: Text(context.tr(transaction.category)),
              trailing: Text(
                formatter.format(transaction.amount),
                style: TextStyle(
                  color: transaction.amount > 0 ? Colors.green : Colors.red,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
```

### Exemple 3 : Bouton avec texte traduit
```dart
ElevatedButton(
  onPressed: () => _saveTransaction(),
  child: Text(context.tr('save')), // "Enregistrer" ou "Save"
)
```

---

## 🔄 Changement dynamique

L'application se met à jour automatiquement lorsque vous changez la langue ou la devise :

1. **Tous les textes** sont retraduits instantanément
2. **Tous les montants** sont reformatés avec la nouvelle devise
3. **Aucun redémarrage** de l'application n'est nécessaire

Les préférences sont sauvegardées localement et persistent entre les sessions.

---

## 🎨 Ajouter de nouvelles traductions

Pour ajouter une nouvelle clé de traduction :

1. Ouvrez `lib/core/services/localization_service.dart`
2. Ajoutez la clé dans les deux maps (`'fr'` et `'en'`)
3. Utilisez la clé dans votre code

```dart
// Dans localization_service.dart
'fr': {
  // ... autres traductions
  'my_new_key': 'Mon nouveau texte',
},
'en': {
  // ... autres traductions
  'my_new_key': 'My new text',
},

// Dans votre widget
Text(context.tr('my_new_key'))
```

---

## 🌐 Ajouter une nouvelle devise

Pour ajouter une nouvelle devise :

1. Ouvrez `lib/core/services/currency_service.dart`
2. Ajoutez la devise dans le map `_currencies`

```dart
'GBP': CurrencyInfo(
  code: 'GBP',
  symbol: '£',
  name: 'British Pound',
  decimalDigits: 2,
  symbolPosition: SymbolPosition.before,
),
```

3. La devise sera automatiquement disponible dans les sélecteurs

---

## ✅ Bonnes pratiques

1. **Toujours utiliser les traductions** pour les textes visibles par l'utilisateur
2. **Toujours formater les montants** avec le service de devise
3. **Tester avec différentes langues** pour vérifier la mise en page
4. **Utiliser des clés descriptives** pour les traductions
5. **Préférer les extensions** (`context.tr()`, `amount.formatCurrency()`) pour un code plus lisible

---

## 🐛 Dépannage

### La langue ne change pas
- Vérifiez que vous utilisez `ref.watch(languageProvider)` et non `ref.read()`
- Assurez-vous que le widget est un `ConsumerWidget` ou utilise `Consumer`

### Les montants ne se reformatent pas
- Vérifiez que vous utilisez `ref.watch(currencyFormatterProvider)` 
- Assurez-vous d'utiliser le formatter du provider et non un formatter statique

### Traduction manquante
- Vérifiez que la clé existe dans `localization_service.dart`
- Si la clé n'existe pas, elle sera affichée telle quelle (fallback)

---

## 📞 Support

Pour toute question ou problème, consultez la documentation complète ou contactez l'équipe de développement.
