import 'dart:io';
import 'package:flutter_driver/flutter_driver.dart';
import 'package:path/path.dart' as path;

/// Helper pour captures d'écran automatisées
/// Prend des captures d'écran pour comparer les écarts de style Gratuit vs Premium
class ScreenshotHelper {
  final FlutterDriver driver;
  final String outputDirectory;

  ScreenshotHelper({
    required this.driver,
    this.outputDirectory = 'test/screenshots',
  });

  /// Prend une capture d'écran et la sauvegarde
  Future<void> takeScreenshot(String filename) async {
    try {
      // Créer le répertoire de sortie s'il n'existe pas
      final dir = Directory(outputDirectory);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      // Prendre la capture d'écran
      final screenshot = await driver.screenshot();

      // Sauvegarder la capture
      final filepath = path.join(outputDirectory, '$filename.png');
      final file = File(filepath);
      await file.writeAsBytes(screenshot);

      print("✅ Capture d'écran sauvegardée: $filepath");
    } catch (e) {
      print("❌ Erreur capture d'écran: $e");
    }
  }

  /// Prend une capture d'écran du thème Gratuit
  Future<void> captureFreeTheme() async {
    await takeScreenshot('free_theme_${DateTime.now().millisecondsSinceEpoch}');
  }

  /// Prend une capture d'écran du thème Premium
  Future<void> capturePremiumTheme() async {
    await takeScreenshot(
      'premium_theme_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Prend une capture d'écran du Dashboard ESG
  Future<void> captureEsgDashboard() async {
    await takeScreenshot(
      'esg_dashboard_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Prend une capture d'écran des widgets Premium
  Future<void> capturePremiumWidgets() async {
    await takeScreenshot(
      'premium_widgets_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Compare deux captures d'écran (placeholder pour implémentation future)
  Future<bool> compareScreenshots(
    String screenshot1,
    String screenshot2,
  ) async {
    // Placeholder pour implémentation future de comparaison d'images
    // Pourrait utiliser une bibliothèque comme image_comparison
    print('Comparaison entre $screenshot1 et $screenshot2');
    return true;
  }

  /// Génère un rapport de comparaison entre captures Gratuit et Premium
  Future<String> generateComparisonReport() async {
    final report = StringBuffer();
    report.writeln('# Rapport de Comparaison Gratuit vs Premium');
    report.writeln('Généré le: ${DateTime.now()}');
    report.writeln('');
    report.writeln('## Captures d\'écran');
    report.writeln('- Thème Gratuit: free_theme_*.png');
    report.writeln('- Thème Premium: premium_theme_*.png');
    report.writeln('- Dashboard ESG: esg_dashboard_*.png');
    report.writeln('- Widgets Premium: premium_widgets_*.png');
    report.writeln('');
    report.writeln('## Analyse des écarts');
    report.writeln('- Couleurs: Vert Émeraude vs Gold');
    report.writeln('- Fond: Blanc cassé vs Thème sombre');
    report.writeln('- Effets: Standard vs Glassmorphism');
    report.writeln('- Widgets: Limités vs Illimités');

    return report.toString();
  }
}
