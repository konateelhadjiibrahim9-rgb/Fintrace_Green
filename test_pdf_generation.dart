import 'lib/data/services/pdf_export_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'lib/firebase_options.dart';

/// Script de test pour la génération de PDF
/// Teste la génération d'un relevé mensuel
void main() async {
  // Initialiser Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('🧪 Test de génération PDF');
  print('==========================');

  // Initialiser le service PDF
  final pdfService = PdfExportService();

  // Générer un relevé mensuel
  print('\n📄 Génération relevé mensuel...');
  try {
    final userId = 'test-user-pdf-001';
    final month = DateTime(2026, 6);
    
    final url = await pdfService.generateMonthlyReport(userId, month);
    
    print('✅ Relevé mensuel généré avec succès');
    print('   - URL: $url');
  } catch (e) {
    print('❌ Erreur génération relevé mensuel: $e');
  }

  print('\n==========================');
  print('✅ Test terminé');
}
