const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const keyFile = path.join(__dirname, 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFile, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function fix() {
  const email = 'admin@fintrace.ci';
  
  const snap = await db.collection('admins').where('email', '==', email).get();
  
  console.log(`Found ${snap.size} admin documents`);
  
  for (const doc of snap.docs) {
    const data = doc.data();
    console.log(`Doc ${doc.id}: hasPassword=${!!data.password}, hasPasswordHash=${!!data.passwordHash}`);
    
    // Delete the one with plain password (no passwordHash)
    if (data.password && !data.passwordHash) {
      await db.collection('admins').doc(doc.id).delete();
      console.log(`Deleted bad admin doc: ${doc.id}`);
    }
  }
  
  process.exit(0);
}

fix().catch(e => {
  console.error(e);
  process.exit(1);
});
