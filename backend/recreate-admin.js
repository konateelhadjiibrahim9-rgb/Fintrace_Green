/**
 * Script pour recréer proprement l'admin avec bcrypt hash
 */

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

async function recreateAdmin() {
  const email = 'admin@fintrace.ci';
  const password = 'FinTrace@SuperAdmin2026!';
  
  console.log('\n=== RECREATING ADMIN ===');
  
  // 1. Delete ALL existing admins with this email
  const snap = await db.collection('admins').where('email', '==', email).get();
  console.log(`Found ${snap.size} existing admin doc(s) to delete`);
  
  for (const doc of snap.docs) {
    await db.collection('admins').doc(doc.id).delete();
    console.log(`Deleted: ${doc.id}`);
  }
  
  // 2. Generate proper bcrypt hash
  console.log('\nGenerating bcrypt hash...');
  const passwordHash = await bcrypt.hash(password, 12);
  console.log(`Hash: ${passwordHash.substring(0, 30)}...`);
  
  // 3. Create new admin document
  console.log('\nCreating new admin...');
  const newAdmin = {
    email,
    passwordHash,  // Only passwordHash, no plain password
    fullName: 'Super Admin',
    role: 'super_admin',
    status: 'active',
    isActive: true,
    permissions: ['all'],
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
    loginCount: 0,
  };
  
  const docRef = await db.collection('admins').add(newAdmin);
  console.log(`✅ Created new admin with ID: ${docRef.id}`);
  
  // 4. Verify it works
  console.log('\nVerifying bcrypt...');
  const isValid = await bcrypt.compare(password, passwordHash);
  console.log(`✅ Bcrypt test: ${isValid}`);
  
  // 5. Add audit log
  await db.collection('admin_audit_logs').add({
    action: 'ADMIN_CREATED',
    adminId: docRef.id,
    email,
    performedBy: 'system',
    timestamp: new Date().toISOString(),
    details: 'Admin recreated with proper bcrypt hash',
  });
  
  console.log('\n✅ DONE! Try logging in with:');
  console.log(`   Email: ${email}`);
  console.log(`   Password: ${password}`);
  
  process.exit(0);
}

recreateAdmin().catch(e => {
  console.error('❌ Error:', e);
  process.exit(1);
});
