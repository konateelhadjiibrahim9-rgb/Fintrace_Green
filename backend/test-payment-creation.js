const admin = require('firebase-admin');

// Initialiser Firebase Admin SDK avec variables d'environnement
const serviceAccount = {
  "type": "service_account",
  "project_id": process.env.FIREBASE_PROJECT_ID || "fintracegreen-e803a",
  "private_key_id": process.env.FIREBASE_PRIVATE_KEY_ID || "",
  "private_key": process.env.FIREBASE_PRIVATE_KEY ? process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n') : "",
  "client_email": process.env.FIREBASE_CLIENT_EMAIL || "",
  "client_id": process.env.FIREBASE_CLIENT_ID || "",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token",
  "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
  "client_x509_cert_url": `https://www.googleapis.com/robot/v1/metadata/x509/${process.env.FIREBASE_CLIENT_EMAIL || ""}`
};

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function testPaymentCreation() {
  console.log('🧪 Test de création de paiement manuel...');
  
  try {
    const testUserId = 'test-user-backend-12345';
    const testAmount = 3000.0;
    const testCurrency = 'XOF';
    const testPaymentMethod = 'orange_money';
    const testPhoneNumber = '0788701817';
    
    const now = new Date();
    const paymentId = db.collection('pending_payments').doc().id;
    const reference = `PAY-${now.getTime()}-${testUserId.substring(0, 4)}`;
    
    const paymentData = {
      id: paymentId,
      userId: testUserId,
      amount: testAmount,
      currency: testCurrency,
      paymentMethod: testPaymentMethod,
      phoneNumber: testPhoneNumber,
      reference: reference,
      status: 'pending',
      createdAt: admin.firestore.Timestamp.fromDate(now),
      processedAt: null,
      processedBy: null
    };
    
    await db.collection('pending_payments').doc(paymentId).set(paymentData);
    
    console.log('✅ Paiement créé avec succès');
    console.log('   - ID Paiement:', paymentId);
    console.log('   - Référence:', reference);
    console.log('   - User ID:', testUserId);
    console.log('   - Amount:', testAmount, testCurrency);
    console.log('   - Payment Method:', testPaymentMethod);
    console.log('   - Phone Number:', testPhoneNumber);
    
    // Vérifier la création du document
    const doc = await db.collection('pending_payments').doc(paymentId).get();
    if (doc.exists) {
      console.log('✅ Document vérifié dans Firestore');
      const data = doc.data();
      console.log('   - Champs présents:', Object.keys(data));
      
      // Vérifier la conformité au schéma
      const requiredFields = ['userId', 'amount', 'status', 'createdAt'];
      const missingFields = requiredFields.filter(field => !(field in data));
      
      if (missingFields.length === 0) {
        console.log('✅ Tous les champs requis sont présents');
      } else {
        console.log('❌ Champs manquants:', missingFields);
      }
      
      // Vérifier les valeurs
      console.log('   - userId:', data.userId);
      console.log('   - amount:', data.amount);
      console.log('   - status:', data.status);
      console.log('   - createdAt:', data.createdAt.toDate().toISOString());
      
    } else {
      console.log('❌ Document non trouvé');
    }
    
    return paymentId;
  } catch (error) {
    console.error('❌ Erreur lors de la création du paiement:', error);
    return null;
  }
}

testPaymentCreation().then(paymentId => {
  console.log('🎉 Test terminé');
  process.exit(0);
}).catch(error => {
  console.error('❌ Erreur:', error);
  process.exit(1);
});
