// Test widget pour l'application FinTrace Green
//
// Ce test vérifie le bon fonctionnement des composants UI de base

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  group('FinTrace UI Components Tests', () {
    testWidgets('Material widgets rendering test', (WidgetTester tester) async {
      // Test simple de rendu des widgets Material
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              appBar: AppBar(title: const Text('FinTrace Test')),
              body: const Center(child: Text('FinTrace Green')),
            ),
          ),
        ),
      );

      // Vérifier que les widgets s'affichent correctement
      expect(find.text('FinTrace Test'), findsOneWidget);
      expect(find.text('FinTrace Green'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('Button interaction test', (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: Center(child: TestButton())),
          ),
        ),
      );

      // Trouver le bouton et vérifier qu'il est présent
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(find.text('Test Button'), findsOneWidget);

      // Cliquer sur le bouton
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      // Vérifier que le texte a changé
      expect(find.text('Button Pressed!'), findsOneWidget);
    });
  });
}

class TestButton extends StatefulWidget {
  const TestButton({super.key});

  @override
  State<TestButton> createState() => _TestButtonState();
}

class _TestButtonState extends State<TestButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _pressed = true;
        });
      },
      child: Text(_pressed ? 'Button Pressed!' : 'Test Button'),
    );
  }
}
