require('dotenv').config();
const { initializeFirebase, getDb } = require('../config/firebase');

async function checkUsersDetails() {
  try {
    console.log('🔍 Vérification détaillée des utilisateurs...');
    
    // Initialiser Firebase
    initializeFirebase();
    const db = getDb();
    
    // Récupérer les utilisateurs
    const usersSnapshot = await db.collection('users').get();
    const users = usersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() }));
    
    console.log('\n📊 UTILISATEURS DÉTAILLÉS:');
    console.log('='.repeat(50));
    
    users.forEach(user => {
      console.log(`\n👤 UTILISATEUR ID: ${user.id}`);
      console.log(`  Nom: ${user.fullName || 'N/A'}`);
      console.log(`  Email: ${user.email || 'N/A'}`);
      console.log(`  Actif: ${user.isActive !== false ? '✅ Oui' : '❌ Non'}`);
      console.log(`  Admin: ${user.isAdmin || user.role === 'admin' || user.role === 'superadmin' ? '✅ Oui' : '❌ Non'}`);
      console.log(`  Rôle: ${user.role || 'user'}`);
      console.log(`  Créé le: ${user.createdAt || 'N/A'}`);
      console.log(`  Dernière connexion: ${user.lastLoginAt || 'Jamais'}`);
    });
    
    console.log('\n📊 STATISTIQUES:');
    console.log('='.repeat(50));
    console.log(`Total utilisateurs: ${users.length}`);
    
    const activeUsers = users.filter(user => user.isActive !== false);
    console.log(`Utilisateurs actifs: ${activeUsers.length}`);
    
    const adminUsers = users.filter(user => 
      user.isAdmin || 
      user.role === 'admin' || 
      user.role === 'superadmin' || 
      user.role === 'superadmin'
    );
    console.log(`Utilisateurs admin: ${adminUsers.length}`);
    
    const regularUsers = users.filter(user => 
      !user.isAdmin && 
      user.role !== 'admin' && 
      user.role !== 'superadmin' && 
      user.role !== 'superadmin'
    );
    console.log(`Utilisateurs réguliers: ${regularUsers.length}`);
    
    console.log('\n📋 VÉRIFICATION TERMINÉE');
    
  } catch (error) {
    console.error('❌ Erreur lors de la vérification:', error.message);
  }
}

checkUsersDetails();
