/**
 * Script pour supprimer tous les admins et créer un seul super admin
 */
const admin = require('firebase-admin');

const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function resetAdmin() {
  try {
    console.log('🔄 Réinitialisation des administrateurs...\n');
    
    // 1. Supprimer tous les documents dans admin_users
    console.log('🗑️ Suppression des admins existants...');
    const adminSnapshot = await db.collection('admin_users').get();
    const deletePromises = adminSnapshot.docs.map(doc => doc.ref.delete());
    await Promise.all(deletePromises);
    console.log(`   ✅ ${adminSnapshot.size} admin(s) supprimé(s)\n`);
    
    // 2. Récupérer l'utilisateur Firebase Auth
    console.log('👤 Récupération de l\'utilisateur Firebase Auth...');
    const userRecord = await admin.auth().getUserByEmail('admin@fintrace.ci');
    console.log(`   UID: ${userRecord.uid}`);
    console.log(`   Email: ${userRecord.email}\n`);
    
    // 3. Mettre à jour le mot de passe dans Firebase Auth
    console.log('🔐 Mise à jour du mot de passe dans Firebase Auth...');
    await admin.auth().updateUser(userRecord.uid, {
      password: 'FinTrace@SuperAdmin2026!'
    });
    console.log('   ✅ Mot de passe mis à jour\n');
    
    // 4. Créer le document admin avec le bon UID (sans hashage - Firebase Auth gère l'auth)
    console.log('📝 Création du super admin...');
    const adminData = {
      id: userRecord.uid, // UID Firebase Auth
      email: 'admin@fintrace.ci',
      fullName: 'Super Administrateur',
      role: 'superadmin',
      password: 'FinTrace@SuperAdmin2026!', // Stocké en clair pour compatibilité
      isActive: true,
      isAdmin: true,
      permissions: ['all'],
      createdAt: new Date().toISOString(),
      lastLoginAt: null,
      loginCount: 0,
      avatar: null
    };
    
    await db.collection('admin_users').doc(userRecord.uid).set(adminData);
    console.log('   ✅ Super admin créé avec succès\n');
    
    // 5. Mettre à jour le document users avec le bon UID
    console.log('📄 Mise à jour du document users...');
    const userDoc = await db.collection('users').doc(userRecord.uid).get();
    
    if (userDoc.exists) {
      await userDoc.ref.update({
        role: 'superadmin',
        isAdmin: true,
        subscription: 'premium',
        subscriptionStatus: 'active',
        updatedAt: new Date().toISOString()
      });
      console.log('   ✅ Document users mis à jour\n');
    } else {
      // Créer le document s'il n'existe pas
      await db.collection('users').doc(userRecord.uid).set({
        uid: userRecord.uid,
        email: 'admin@fintrace.ci',
        displayName: 'Super Administrateur',
        role: 'superadmin',
        isAdmin: true,
        subscription: 'premium',
        subscriptionStatus: 'active',
        isActive: true,
        createdAt: new Date().toISOString(),
        lastLoginAt: null,
        stats: {
          totalTransactions: 0,
          lastActivity: null
        }
      });
      console.log('   ✅ Document users créé\n');
    }
    
    console.log('🎉 Réinitialisation terminée avec succès !');
    console.log('\n📋 Identifiants de connexion:');
    console.log('   Email: admin@fintrace.ci');
    console.log('   Mot de passe: FinTrace@SuperAdmin2026!');
    console.log('\n💡 Déconnectez-vous et reconnectez-vous pour appliquer les changements.');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    if (error.code === 'auth/user-not-found') {
      console.error('\n⚠️ L\'utilisateur admin@fintrace.ci n\'existe pas dans Firebase Auth.');
      console.error('   Création de l\'utilisateur...');
      
      try {
        const newUser = await admin.auth().createUser({
          email: 'admin@fintrace.ci',
          password: 'FinTrace@SuperAdmin2026!',
          displayName: 'Super Administrateur',
          emailVerified: true
        });
        
        const adminData = {
          id: newUser.uid,
          email: 'admin@fintrace.ci',
          fullName: 'Super Administrateur',
          role: 'superadmin',
          password: 'FinTrace@SuperAdmin2026!',
          isActive: true,
          isAdmin: true,
          permissions: ['all'],
          createdAt: new Date().toISOString(),
          lastLoginAt: null,
          loginCount: 0
        };
        
        await db.collection('admin_users').doc(newUser.uid).set(adminData);
        await db.collection('users').doc(newUser.uid).set({
          uid: newUser.uid,
          email: 'admin@fintrace.ci',
          displayName: 'Super Administrateur',
          role: 'superadmin',
          isAdmin: true,
          subscription: 'premium',
          subscriptionStatus: 'active',
          isActive: true,
          createdAt: new Date().toISOString(),
          stats: { totalTransactions: 0 }
        });
        
        console.log('✅ Utilisateur créé et configuré avec succès !');
      } catch (createError) {
        console.error('❌ Erreur lors de la création:', createError.message);
      }
    }
  } finally {
    process.exit(0);
  }
}

resetAdmin();
