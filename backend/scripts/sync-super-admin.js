/**
 * Script pour synchroniser le document Super Admin avec la structure complète
 * Ajoute isActive et autres champs manquants pour la cohérence
 */

const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const keyFilePath = path.join(__dirname, '..', 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyFilePath, 'utf8'));

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: serviceAccount.projectId,
});

const db = admin.firestore();

const SUPER_ADMIN_EMAIL = 'fintracegreen@gmail.com';

async function syncSuperAdmin() {
  try {
    console.log('🔄 Synchronisation du Super Admin...');
    console.log('📧 Email:', SUPER_ADMIN_EMAIL);
    console.log('');

    const userQuery = await db.collection('users')
      .where('email', '==', SUPER_ADMIN_EMAIL)
      .limit(1)
      .get();

    if (userQuery.empty) {
      console.error('❌ Utilisateur non trouvé');
      process.exit(1);
    }

    const userDoc = userQuery.docs[0];
    const userData = userDoc.data();
    
    console.log('📋 Données actuelles:', JSON.stringify(userData, null, 2));
    console.log('');

    // Vérifier et ajouter les champs manquants
    const updates = {};
    
    if (userData.isActive === undefined) {
      updates.isActive = true;
      console.log('➕ Ajout: isActive = true');
    }
    
    if (userData.isAdmin === undefined) {
      updates.isAdmin = true;
      console.log('➕ Ajout: isAdmin = true');
    }
    
    if (!userData.permissions || userData.permissions.length === 0) {
      updates.permissions = [
        'users:read', 'users:write', 'users:delete',
        'admins:read', 'admins:write', 'admins:delete',
        'subscriptions:read', 'subscriptions:write',
        'transactions:read', 'transactions:write',
        'audit:read', 'settings:read', 'settings:write',
        'system:diagnostic', 'system:analytics'
      ];
      console.log('➕ Ajout: permissions complètes');
    }

    if (Object.keys(updates).length > 0) {
      updates.updatedAt = new Date().toISOString();
      await userDoc.ref.update(updates);
      console.log('');
      console.log('✅ Document synchronisé avec succès !');
    } else {
      console.log('✅ Document déjà complet, aucune mise à jour nécessaire');
    }

    // Vérifier le résultat
    const updatedDoc = await userDoc.ref.get();
    console.log('');
    console.log('📋 Données finales:', JSON.stringify(updatedDoc.data(), null, 2));
  } catch (error) {
    console.error('❌ Erreur:', error.message);
    process.exit(1);
  } finally {
    await admin.app().delete();
  }
}

syncSuperAdmin();
