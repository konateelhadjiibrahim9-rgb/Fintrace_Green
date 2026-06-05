import 'lib/data/services/manual_payment_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'lib/firebase_options.dart';

/// Script de test pour simuler la création d'un paiement manuel
/// et valider l'intégrité des données dans Firestore

void main() async {
  // Initialiser Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final paymentService = ManualPaymentService();

  // Simuler la création d'un paiement manuel
  print('🧪 Simulation création paiement manuel...');
  
  final testUserId = 'test-user-12345';
  final testAmount = 3000.0;
  final testCurrency = 'XOF';
  final testPaymentMethod = 'orange_money';
  final testPhoneNumber = '0788701817';

  final paymentId = await paymentService.initiatePayment(
    userId: testUserId,
    amount: testAmount,
    currency: testCurrency,
    paymentMethod: testPaymentMethod,
    phoneNumber: testPhoneNumber,
  );

  if (paymentId != null) {
    print('✅ Paiement créé avec succès: $paymentId');
    print('   - User ID: $testUserId');
    print('   - Amount: $testAmount $testCurrency');
    print('   - Payment Method: $testPaymentMethod');
    print('   - Phone Number: $testPhoneNumber');
  } else {
    print('❌ Erreur lors de la création du paiement');
  }
}
