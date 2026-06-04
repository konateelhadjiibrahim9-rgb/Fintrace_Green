import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/material.dart';
import 'package:fin_trace/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('TC-AUTH-001: Inscription nouvel utilisateur', () {
    testWidgets('Inscription complète avec vérification', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Étape 1: Vérifier page d'accueil
      expect(find.text('Se connecter'), findsOneWidget);

      // Étape 2: Tap "S'inscrire"
      await tester.tap(find.text("S'inscrire"));
      await tester.pumpAndSettle();

      // Étape 3: Remplir formulaire
      await tester.enterText(find.byKey(const Key('email_field')), 'test.free@fintrace.green');
      await tester.enterText(find.byKey(const Key('password_field')), 'Test123!');
      await tester.enterText(find.byKey(const Key('phone_field')), '+22507070707');
      await tester.enterText(find.byKey(const Key('name_field')), 'Test User');
      
      await tester.pumpAndSettle();

      // Étape 6: Tap "Créer mon compte"
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();

      // Vérification dashboard
      expect(find.text('Dashboard'), findsOneWidget);
    });
  });

  group('TC-TRANS-001: Ajouter transaction (Free)', () {
    testWidgets('Créer transaction dépense', (WidgetTester tester) async {
      // Setup: Se connecter
      app.main();
      await tester.pumpAndSettle();
      
      // Étape 1: Tap "+" pour nouvelle transaction
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      // Étape 2: Sélectionner type Dépense
      await tester.tap(find.text('Dépense'));
      await tester.pumpAndSettle();

      // Étape 3: Saisir montant
      await tester.enterText(find.byKey(const Key('amount_field')), '5000');
      await tester.pumpAndSettle();

      // Étape 4: Sélectionner catégorie
      await tester.tap(find.text('Alimentation'));
      await tester.pumpAndSettle();

      // Étape 5: Description
      await tester.enterText(find.byKey(const Key('description_field')), 'Marché');
      await tester.pumpAndSettle();

      // Étape 6: Enregistrer
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      // Vérification
      expect(find.text('5000 FCFA'), findsOneWidget);
    });
  });

  group('TC-BUDGET-001: Créer budget (Free)', () {
    testWidgets('Créer budget mensuel', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Étape 1: Onglet Budget
      await tester.tap(find.text('Budget'));
      await tester.pumpAndSettle();

      // Étape 2: Tap "+ Nouveau budget"
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      // Étape 3-7: Remplir formulaire
      await tester.enterText(find.byKey(const Key('budget_name')), 'Courses');
      await tester.enterText(find.byKey(const Key('budget_amount')), '50000');
      await tester.pumpAndSettle();

      // Étape 8: Enregistrer
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      // Vérification
      expect(find.text('Courses'), findsOneWidget);
    });
  });
}
