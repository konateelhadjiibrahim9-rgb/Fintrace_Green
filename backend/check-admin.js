const admin = require('firebase-admin');
const bcrypt = require('bcryptjs');
const fs = require('fs');
const path = require('path');

const keyFile = path.join(__dirname, 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFile, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function check() {
  const email = 'admin@fintrace.ci';
  const password = 'FinTrace@SuperAdmin2026!';
  
  console.log('\n=== CHECKING ADMIN ===');
  
  const snap = await db.collection('admins').where('email', '==', email).get();
  
  if (snap.empty) {
    console.log('❌ Admin NOT FOUND');
    process.exit(1);
  }
  
  console.log(`Found ${snap.size} admin doc(s)`);
  
  for (const doc of snap.docs) {
    const data = doc.data();
    console.log(`\nDoc ID: ${doc.id}`);
    console.log(`- status: ${data.status}`);
    console.log(`- has password (plain): ${!!data.password}`);
    console.log(`- has passwordHash: ${!!data.passwordHash}`);
    
    if (data.passwordHash) {
      console.log(`- passwordHash length: ${data.passwordHash.length}`);
      console.log(`- passwordHash starts with: ${data.passwordHash.substring(0, 30)}...`);
      
      // Test bcrypt compare
      const isValid = await bcrypt.compare(password, data.passwordHash);
      console.log(`- bcrypt test result: ${isValid}`);
    }
    
    if (data.password) {
      console.log(`- WARNING: plain password exists!`);
    }
  }
  
  // Generate new hash for comparison
  const newHash = await bcrypt.hash(password, 12);
  console.log(`\nNew bcrypt hash (for reference): ${newHash.substring(0, 30)}...`);
  
  process.exit(0);
}

check().catch(e => {
  console.error(e);
  process.exit(1);
});
