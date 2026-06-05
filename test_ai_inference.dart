import 'lib/ai/services/ai_recommendation_service.dart';
import 'lib/ai/services/transaction_pipeline.dart';
import 'package:firebase_core/firebase_core.dart';
import 'lib/firebase_options.dart';

/// Script de test pour l'inférence IA TFLite
/// Teste le pipeline de traitement des transactions et la génération de recommandations
void main() async {
  // Initialiser Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('🧪 Test d\'inférence IA TFLite');
  print('================================');

  // Initialiser le service IA
  final aiService = AiRecommendationService();
  await aiService.initialize();

  // Initialiser le pipeline
  final pipeline = TransactionPipeline();

  // Créer une transaction de test
  final testTransaction = {
    'id': 'test-transaction-001',
    'userId': 'test-user-ai-001',
    'amount': 5000.0,
    'category': 'Transport',
    'date': DateTime.now().toIso8601String(),
    'description': 'Ticket de bus',
  };

  print('\n📝 Transaction de test:');
  print('   - ID: ${testTransaction['id']}');
  print('   - Montant: ${testTransaction['amount']} FCFA');
  print('   - Catégorie: ${testTransaction['category']}');
  print('   - Description: ${testTransaction['description']}');

  // Valider la transaction
  print('\n✅ Validation transaction:');
  final isValid = pipeline.validateTransaction(testTransaction);
  print('   - Valide: $isValid');

  if (!isValid) {
    print('❌ Transaction invalide, arrêt du test');
    return;
  }

  // Nettoyer la transaction
  print('\n🧹 Nettoyage transaction:');
  final cleanedTransaction = pipeline.cleanTransaction(testTransaction);
  print('   - Catégorie normalisée: ${cleanedTransaction['category']}');

  // Préparer le vecteur d'entrée
  print('\n📊 Préparation vecteur d\'entrée:');
  final inputVector = pipeline.prepareInputVector(cleanedTransaction);
  print('   - Taille vecteur: ${inputVector.length} features');
  print('   - Montant normalisé: ${inputVector[0].toStringAsFixed(4)}');
  print('   - Encodage catégorie: ${inputVector.sublist(1).take(3).toList()}');

  // Classifier la transaction
  print('\n🏷️ Classification transaction:');
  final category = await aiService.classifyTransaction(cleanedTransaction);
  print('   - Catégorie ESG: $category');

  // Analyser la transaction
  print('\n🔍 Analyse transaction:');
  final analysis = await aiService.analyzeTransaction(cleanedTransaction);
  print('   - Impact: ${analysis['impact']}');
  print('   - Conseil: ${analysis['advice']}');

  // Calculer le score ESG
  print('\n📊 Calcul score ESG:');
  final esgScore = await aiService.calculateEsgScore('test-user-ai-001');
  print('   - Score ESG: $esgScore');

  // Générer des recommandations
  print('\n💡 Génération recommandations:');
  final recommendations = await aiService.generateRecommendations(esgScore);
  print('   - Nombre de recommandations: ${recommendations.length}');
  for (var i = 0; i < recommendations.length; i++) {
    print('   ${i + 1}. ${recommendations[i]}');
  }

  // Traiter la transaction complète
  print('\n🔄 Traitement transaction complet:');
  final result = await pipeline.processTransaction(cleanedTransaction);
  print('   - Transaction ID: ${result['transactionId']}');
  print('   - Catégorie: ${result['category']}');
  print('   - Score ESG: ${result['esgScore']}');
  print('   - Recommandations: ${result['recommendations'].length}');

  print('\n✅ Test d\'inférence IA terminé avec succès');
  print('================================');
}
