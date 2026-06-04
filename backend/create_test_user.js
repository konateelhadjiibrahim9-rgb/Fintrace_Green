const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');

// Initialize Firebase Admin using the same configuration as the backend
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
  console.error('Place serviceAccountKey.json in backend/ or set FIREBASE_CLIENT_EMAIL and FIREBASE_PRIVATE_KEY');
  process.exit(1);
}

admin.initializeApp({
  credential,
  storageBucket: `${projectId}.firebasestorage.app`,
});

const db = admin.firestore();
const auth = admin.auth();

async function createTestUser() {
  try {
    console.log('Creating test user...');
    
    const email = 'testuser@fintrace.com';
    const password = 'TestUser123!';
    const fullName = 'Test User Mobile Money';
    const phoneNumber = '+2250789654123';
    
    // Create Firebase Auth user
    const userRecord = await auth.createUser({
      email,
      password,
      displayName: fullName,
      phoneNumber,
    });
    
    console.log('Firebase Auth user created:', userRecord.uid);
    
    // Create user profile in Firestore
    const now = new Date().toISOString();
    const userProfile = {
      uid: userRecord.uid,
      email,
      fullName,
      displayName: fullName,
      phoneNumber,
      profileImage: null,
      role: 'user',
      status: 'active',
      subscription: 'free',
      createdAt: now,
      updatedAt: now,
      lastLoginAt: now,
      metadata: {
        platform: 'mobile',
        registrationSource: 'test_script',
      },
    };
    
    await db.collection('users').doc(userRecord.uid).set(userProfile);
    console.log('User profile created in Firestore');
    
    // Create Mobile Money account
    const mobileMoneyAccount = {
      id: 'mm_' + Date.now(),
      userId: userRecord.uid,
      provider: 'orangeMoney',
      phoneNumber: phoneNumber,
      accountName: 'Orange Money Principal',
      isActive: true,
      createdAt: now,
      updatedAt: now,
      currentBalance: 50000.0,
      currency: 'XOF',
      isDefault: true,
      color: '#FF7900',
      icon: 'O',
    };
    
    await db.collection('users')
      .doc(userRecord.uid)
      .collection('mobileMoneyAccounts')
      .doc(mobileMoneyAccount.id)
      .set(mobileMoneyAccount);
    
    console.log('Mobile Money account created:', mobileMoneyAccount);
    console.log('\n=== Test User Created Successfully ===');
    console.log('Email:', email);
    console.log('Password:', password);
    console.log('User ID:', userRecord.uid);
    console.log('Mobile Money Account:', mobileMoneyAccount.accountName);
    console.log('Mobile Money Balance:', mobileMoneyAccount.currentBalance, 'FCFA');
    
  } catch (error) {
    console.error('Error creating test user:', error);
  }
}

createTestUser().then(() => {
  console.log('\nScript completed');
  process.exit(0);
}).catch((error) => {
  console.error('Script failed:', error);
  process.exit(1);
});
