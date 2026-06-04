const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const keyFile = path.join(__dirname, 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFile, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function update() {
  const email = 'admin@fintrace.ci';
  const password = 'FinTrace@SuperAdmin2026!';
  
  const snap = await db.collection('admins').where('email', '==', email).get();
  
  if (snap.empty) {
    console.log('Admin not found! Creating new admin...');
    await db.collection('admins').add({
      email,
      password,
      role: 'super_admin',
      name: 'Super Admin',
      createdAt: new Date()
    });
    console.log('Admin created successfully');
  } else {
    snap.forEach(async (doc) => {
      await db.collection('admins').doc(doc.id).update({ password });
      console.log('Password updated for', email);
    });
  }
  
  process.exit(0);
}

update().catch(e => {
  console.error(e);
  process.exit(1);
});
