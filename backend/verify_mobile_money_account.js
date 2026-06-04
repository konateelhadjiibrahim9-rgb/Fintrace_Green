const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');

// Initialize Firebase Admin
let credential;
const projectId = process.env.FIREBASE_PROJECT_ID || 'fintracegreen-e803a';

const keyFilePath = path.join(__dirname, 'serviceAccountKey.json');
if (fs.existsSync(keyFilePath)) {
  const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));
  credential = admin.credential.cert(serviceAccount);
  console.log('Using serviceAccountKey.json');
} else if (process.env.FIREBASE_CLIENT_EMAIL && process.env.FIREBASE_PRIVATE_KEY) {
  credential = admin.credential.cert({
    projectId,
    clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
    privateKey: process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
  });
  console.log('Using environment variables');
} else {
  console.error('No Firebase configuration found!');
  process.exit(1);
}

admin.initializeApp({
  credential,
  storageBucket: `${projectId}.firebasestorage.app`,
});

const db = admin.firestore();

async function verifyMobileMoneyAccount() {
  try {
    const userId = 'PBwId3EVusdiySQbL5owlsQyMok1';
    console.log('Verifying Mobile Money account for user:', userId);
    
    // Get user profile
    const userDoc = await db.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      console.error('User not found!');
      return;
    }
    console.log('✅ User found:', userDoc.data().email);
    
    // Get Mobile Money accounts
    const mmAccountsSnapshot = await db.collection('users')
      .doc(userId)
      .collection('mobileMoneyAccounts')
      .get();
    
    console.log('\n=== Mobile Money Accounts ===');
    if (mmAccountsSnapshot.empty) {
      console.log('❌ No Mobile Money accounts found');
    } else {
      mmAccountsSnapshot.forEach((doc) => {
        const account = doc.data();
        console.log('✅ Account ID:', doc.id);
        console.log('   Provider:', account.provider);
        console.log('   Account Name:', account.accountName);
        console.log('   Phone Number:', account.phoneNumber);
        console.log('   Balance:', account.currentBalance, account.currency);
        console.log('   Is Default:', account.isDefault);
        console.log('   Is Active:', account.isActive);
        console.log('   Created At:', account.createdAt);
        console.log('');
      });
    }
    
    console.log('=== Verification Complete ===');
  } catch (error) {
    console.error('Error verifying Mobile Money account:', error);
  }
}

verifyMobileMoneyAccount().then(() => {
  process.exit(0);
}).catch((error) => {
  console.error('Script failed:', error);
  process.exit(1);
});
