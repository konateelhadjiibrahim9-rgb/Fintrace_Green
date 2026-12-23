/**
 * Debug authentification - Simule la logique du backend
 */

import admin from 'firebase-admin';
import bcrypt from 'bcryptjs';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { dirname } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

// Charger serviceAccountKey.json
const keyFilePath = path.join(__dirname, '..', '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'fintracegreen-e803a'
});

const db = admin.firestore();

async function debugAuth() {
  console.log('='.repeat(60));
  console.log('🔍 DEBUG AUTHENTIFICATION');
  console.log('='.repeat(60));
  
  const email = 'admin@fintrace.ci';
  const password = process.env.ADMIN_DEFAULT_PASSWORD;
  
  console.log(`\n📧 Email: ${email}`);
  console.log(`🔑 Password: ${password}`);
  
  // Test 1: Chercher dans admins
  console.log('\n1️⃣ Collection: admins');
  try {
    const adminQuery = await db.collection('admins')
      .where('email', '==', email)
      .where('status', '==', 'active')
      .limit(1)
      .get();
    
    console.log(`   Found: ${adminQuery.size} docs`);
    if (adminQuery.size > 0) {
      const d = adminQuery.docs[0].data();
      console.log('   Has password:', !!d.password);
      console.log('   Has passwordHash:', !!d.passwordHash);
    }
  } catch (e) {
    console.log('   ❌ Error:', e.message);
  }
  
  // Test 2: Chercher dans admin_users
  console.log('\n2️⃣ Collection: admin_users');
  try {
    const adminQuery = await db.collection('admin_users')
      .where('email', '==', email)
      .where('isActive', '==', true)
      .limit(1)
      .get();
    
    console.log(`   Found: ${adminQuery.size} docs`);
    if (adminQuery.size > 0) {
      const doc = adminQuery.docs[0];
      const d = doc.data();
      console.log('   Doc ID:', doc.id);
      console.log('   Has password:', !!d.password);
      console.log('   Has passwordHash:', !!d.passwordHash);
      console.log('   isActive:', d.isActive);
      
      // Test password
      const passwordField = d.password || d.passwordHash;
      console.log('   Password field used:', passwordField ? passwordField.substring(0, 30) + '...' : 'none');
      
      if (passwordField) {
        const isPasswordValid = await bcrypt.compare(password, passwordField);
        console.log('   Password valid:', isPasswordValid);
      }
    }
  } catch (e) {
    console.log('   ❌ Error:', e.message);
  }
  
  // Test 3: Chercher dans users
  console.log('\n3️⃣ Collection: users');
  try {
    const adminQuery = await db.collection('users')
      .where('profile.email', '==', email)
      .where('isAdmin', '==', true)
      .where('isActive', '==', true)
      .limit(1)
      .get();
    
    console.log(`   Found: ${adminQuery.size} docs`);
    if (adminQuery.size > 0) {
      const d = adminQuery.docs[0].data();
      console.log('   Has password:', !!d.password);
      console.log('   Has passwordHash:', !!d.passwordHash);
    }
  } catch (e) {
    console.log('   ❌ Error:', e.message);
  }
  
  // Test 4: Recherche simple sans filtres
  console.log('\n4️⃣ Collection: admin_users (sans filtre isActive)');
  try {
    const allAdmins = await db.collection('admin_users')
      .where('email', '==', email)
      .limit(5)
      .get();
    
    console.log(`   Found: ${allAdmins.size} docs`);
    allAdmins.forEach(doc => {
      const d = doc.data();
      console.log(`   - Doc ID: ${doc.id}`);
      console.log(`     isActive: ${d.isActive}`);
      console.log(`     Has password: ${!!d.password}`);
    });
  } catch (e) {
    console.log('   ❌ Error:', e.message);
  }
  
  console.log('\n' + '='.repeat(60));
  process.exit(0);
}

debugAuth().catch(e => {
  console.error('Error:', e);
  process.exit(1);
});
