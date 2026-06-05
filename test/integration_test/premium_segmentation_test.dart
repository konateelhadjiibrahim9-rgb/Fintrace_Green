import 'package:flutter_driver/flutter_driver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_driver/src/finders.dart' as driver_finders;

/// Tests d'intégration pour valider la segmentation Gratuit/Premium
/// Utilise Flutter Driver pour automatiser les tests UI
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Segmentation Premium Tests', () {
    late FlutterDriver driver;

    setUpAll(() async {
      driver = await FlutterDriver.connect();
    });

    tearDownAll(() async {
      await driver.close();
    });

    test('Vérifier thème Gratuit par défaut', () async {
      // Attendre que l'application se charge
      await driver.waitFor(driver_finders.find.byValueKey('home_screen'));

      // Vérifier que le thème est en mode Gratuit (light)
      final themeMode = await driver.getText(driver_finders.find.byValueKey('theme_mode'));
      expect(themeMode, 'free');
    });

    test('Basculer vers mode Premium', () async {
      // Cliquer sur le bouton de basculement de thème
      await driver.tap(driver_finders.find.byValueKey('toggle_theme_button'));

      // Attendre que le thème change
      await driver.waitFor(driver_finders.find.byValueKey('premium_theme_active'));

      // Vérifier que le thème est en mode Premium (dark)
      final themeMode = await driver.getText(driver_finders.find.byValueKey('theme_mode'));
      expect(themeMode, 'premium');
    });

    test('Capturer écran thème Gratuit', () async {
      // S'assurer d'être en mode Gratuit
      await driver.tap(driver_finders.find.byValueKey('set_free_mode'));

      // Attendre que le thème s'applique
      await Future.delayed(const Duration(seconds: 2));

      // Prendre une capture d'écran
      final screenshot = await driver.screenshot();
      // Sauvegarder la capture
      // screenshot.writeAsFileSync('screenshots/free_theme.png');
    });

    test('Capturer écran thème Premium', () async {
      // Basculer vers mode Premium
      await driver.tap(driver_finders.find.byValueKey('toggle_theme_button'));

      // Attendre que le thème s'applique
      await Future.delayed(const Duration(seconds: 2));

      // Prendre une capture d'écran
      final screenshot = await driver.screenshot();
      // Sauvegarder la capture
      // screenshot.writeAsFileSync('screenshots/premium_theme.png');
    });

    test('Vérifier widgets Premium débloqués', () async {
      // Basculer vers mode Premium
      await driver.tap(driver_finders.find.byValueKey('toggle_theme_button'));

      // Attendre que les widgets Premium apparaissent
      await driver.waitFor(driver_finders.find.byValueKey('premium_widget'));

      // Vérifier que les widgets Premium sont visibles
      final premiumWidgetVisible = await driver.getText(driver_finders.find.byValueKey('premium_widget'));
      expect(premiumWidgetVisible, isNotNull);
    });

    test('Vérifier widgets Premium bloqués en mode Gratuit', () async {
      // Basculer vers mode Gratuit
      await driver.tap(driver_finders.find.byValueKey('set_free_mode'));

      // Attendre que le thème s'applique
      await Future.delayed(const Duration(seconds: 2));

      // Vérifier que les widgets Premium ne sont pas visibles
      final premiumWidgetExists = await driver.getText(driver_finders.find.byValueKey('premium_widget'));
      expect(premiumWidgetExists, isNull);
    });
  });
}
