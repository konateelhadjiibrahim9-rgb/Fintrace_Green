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
  
  if (snap.empty) {
    console.log('Admin not found!');
    process.exit(1);
  }
  
  snap.forEach(async (doc) => {
    await db.collection('admins').doc(doc.id).update({
      password: admin.firestore.FieldValue.delete(),
      updatedAt: new Date().toISOString()
    });
    console.log('Removed plain password field. Now only passwordHash remains.');
  });
  
  process.exit(0);
}

fix().catch(e => {
  console.error(e);
  process.exit(1);
});
