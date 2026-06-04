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

async function fix() {
  const email = 'admin@fintrace.ci';
  const password = 'FinTrace@SuperAdmin2026!';
  
  // Generate proper bcrypt hash
  const hash = await bcrypt.hash(password, 12);
  console.log('Generated hash:', hash.substring(0, 20) + '...');
  
  const snap = await db.collection('admins').where('email', '==', email).get();
  
  if (snap.empty) {
    console.log('Admin not found!');
    process.exit(1);
  }
  
  for (const doc of snap.docs) {
    await db.collection('admins').doc(doc.id).update({
      passwordHash: hash,
      password: admin.firestore.FieldValue.delete(),
      status: 'active',
      updatedAt: new Date().toISOString()
    });
    console.log('Updated admin doc:', doc.id);
  }
  
  console.log('Done! Admin now has bcrypt passwordHash and no plain password.');
  process.exit(0);
}

fix().catch(e => {
  console.error(e);
  process.exit(1);
});
