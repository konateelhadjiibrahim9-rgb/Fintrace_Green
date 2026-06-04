const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const keyFile = path.join(__dirname, 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFile, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function fixAdmin() {
  const email = 'admin@fintrace.ci';
  
  const snap = await db.collection('admins').where('email', '==', email).get();
  
  if (snap.empty) {
    console.log('Admin not found!');
    process.exit(1);
  }
  
  snap.forEach(async (doc) => {
    await db.collection('admins').doc(doc.id).update({
      status: 'active',
      updatedAt: new Date().toISOString()
    });
    console.log('Admin status updated to active');
  });
  
  process.exit(0);
}

fixAdmin().catch(e => {
  console.error(e);
  process.exit(1);
});
