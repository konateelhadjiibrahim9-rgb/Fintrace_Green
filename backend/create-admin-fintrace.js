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
const auth = admin.auth();

async function createAdmin() {
  const email = 'admin@fintrace.ci';
  const password = 'FinTrace@SuperAdmin2026!';
  
  console.log('\n=== CRÉATION ADMIN FINTRACE ===');
  console.log(`Email: ${email}`);
  
  try {
    // Créer l'utilisateur dans Firebase Auth
    const userRecord = await auth.createUser({
      email: email,
      password: password,
      emailVerified: true
    });
    
    console.log(`✅ Utilisateur Firebase Auth créé: ${userRecord.uid}`);
    
    // Créer le profil dans Firestore
    const adminData = {
      uid: userRecord.uid,
      email: email,
      role: 'admin',
      status: 'active',
      passwordHash: await bcrypt.hash(password, 12),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp()
    };
    
    await db.collection('admins').doc(userRecord.uid).set(adminData);
    console.log(`✅ Profil Firestore créé`);
    
    // Définir les custom claims
    await auth.setCustomUserClaims(userRecord.uid, { role: 'admin' });
    console.log(`✅ Custom claims définis`);
    
    console.log('\n✅ Compte Admin créé avec succès !');
    console.log(`📋 Identifiants :`);
    console.log(`   Email : ${email}`);
    console.log(`   Mot de passe : ${password}`);
    
  } catch (error) {
    if (error.code === 'auth/email-already-exists') {
      console.log('ℹ️  Utilisateur existe déjà, mise à jour du mot de passe...');
      
      // Récupérer l'utilisateur existant
      const userRecord = await auth.getUserByEmail(email);
      
      // Mettre à jour le mot de passe
      await auth.updateUser(userRecord.uid, { password: password });
      console.log('✅ Mot de passe mis à jour');
      
      // Mettre à jour Firestore
      const adminRef = db.collection('admins').doc(userRecord.uid);
      const doc = await adminRef.get();
      
      if (doc.exists) {
        await adminRef.update({
          passwordHash: await bcrypt.hash(password, 12),
          status: 'active',
          updatedAt: admin.firestore.FieldValue.serverTimestamp()
        });
        console.log('✅ Profil Firestore mis à jour');
      } else {
        const adminData = {
          uid: userRecord.uid,
          email: email,
          role: 'admin',
          status: 'active',
          passwordHash: await bcrypt.hash(password, 12),
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp()
        };
        await adminRef.set(adminData);
        console.log('✅ Profil Firestore créé');
      }
      
      // Définir les custom claims
      await auth.setCustomUserClaims(userRecord.uid, { role: 'admin' });
      console.log('✅ Custom claims définis');
      
      console.log('\n✅ Compte Admin mis à jour avec succès !');
      console.log(`📋 Identifiants :`);
      console.log(`   Email : ${email}`);
      console.log(`   Mot de passe : ${password}`);
    } else {
      console.error('❌ Erreur:', error);
      process.exit(1);
    }
  }
  
  process.exit(0);
}

createAdmin().catch(e => {
  console.error(e);
  process.exit(1);
});
