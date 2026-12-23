const axios = require('axios');

async function getAllUsersData() {
  try {
    console.log('🔍 RÉCUPÉRATION DE TOUTES LES DONNÉES DES UTILISATEURS\n');
    console.log('=' .repeat(60));

    // 1. Login admin
    console.log('1️⃣ Connexion administrateur...');
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Récupérer tous les utilisateurs
    console.log('2️⃣ Récupération de tous les utilisateurs...');
    
    const usersResponse = await axios.get('http://localhost:3000/api/users', {
      headers: { 'Authorization': `Bearer ${token}` }
    });
    
    const users = usersResponse.data.data.users || [];
    console.log(`📊 Nombre total d'utilisateurs: ${users.length}\n`);

    // 3. Afficher les données détaillées
    console.log('3️⃣ DONNÉES DÉTAILLÉES DES UTILISATEURS');
    console.log('=' .repeat(60));
    
    users.forEach((user, index) => {
      console.log(`\n👤 UTILISATEUR #${index + 1}`);
      console.log('-'.repeat(40));
      
      // Informations de base
      console.log('📋 INFORMATIONS DE BASE:');
      console.log(`   • ID: ${user.uid || user.id || 'N/A'}`);
      console.log(`   • Email: ${user.email || user.profile?.email || 'N/A'}`);
      console.log(`   • Nom complet: ${user.fullName || user.profile?.firstName && user.profile?.lastName ? `${user.profile.firstName} ${user.profile.lastName}` : 'N/A'}`);
      console.log(`   • Prénom: ${user.profile?.firstName || 'N/A'}`);
      console.log(`   • Nom: ${user.profile?.lastName || 'N/A'}`);
      
      // Statut et rôle
      console.log('\n🔐 STATUT ET RÔLE:');
      console.log(`   • Rôle: ${user.role || 'N/A'}`);
      console.log(`   • isAdmin: ${user.isAdmin || false}`);
      console.log(`   • isActive: ${user.isActive !== false ? 'Actif' : 'Inactif'}`);
      console.log(`   • Statut: ${user.isActive !== false ? 'active' : 'suspended'}`);
      
      // Segmentation
      console.log('\n📊 SEGMENTATION:');
      console.log(`   • Segment: ${user.segmentation?.segment || 'N/A'}`);
      console.log(`   • Type: ${user.segmentation?.type || 'N/A'}`);
      
      // Permissions
      console.log('\n🔑 PERMISSIONS:');
      if (user.permissions && user.permissions.length > 0) {
        console.log(`   • Permissions: [${user.permissions.join(', ')}]`);
      } else {
        console.log('   • Permissions: Aucune');
      }
      
      // Abonnement
      console.log('\n💳 ABONNEMENT:');
      console.log(`   • Type: ${user.subscription || 'N/A'}`);
      console.log(`   • Statut: ${user.subscriptionStatus || 'N/A'}`);
      
      // Dates
      console.log('\n📅 DATES:');
      console.log(`   • Création: ${user.createdAt ? new Date(user.createdAt).toLocaleString('fr-FR') : 'N/A'}`);
      console.log(`   • Dernière mise à jour: ${user.updatedAt ? new Date(user.updatedAt).toLocaleString('fr-FR') : 'N/A'}`);
      console.log(`   • Dernière connexion: ${user.lastLogin ? (user.lastLogin._seconds ? new Date(user.lastLogin._seconds * 1000).toLocaleString('fr-FR') : new Date(user.lastLogin).toLocaleString('fr-FR')) : 'N/A'}`);
      
      // Informations de contact
      console.log('\n📞 INFORMATIONS DE CONTACT:');
      console.log(`   • Téléphone: ${user.profile?.phone || user.phone || 'N/A'}`);
      console.log(`   • Adresse: ${user.profile?.address || user.address || 'N/A'}`);
      console.log(`   • Ville: ${user.profile?.city || user.city || 'N/A'}`);
      console.log(`   • Pays: ${user.profile?.country || user.country || 'N/A'}`);
      
      // Préférences
      console.log('\n⚙️ PRÉFÉRENCES:');
      console.log(`   • Langue: ${user.preferences?.language || 'fr'}`);
      console.log(`   • Fuseau horaire: ${user.preferences?.timezone || 'Europe/Paris'}`);
      console.log(`   • Notifications: ${user.preferences?.notifications !== false ? 'Activées' : 'Désactivées'}`);
      console.log(`   • Thème: ${user.preferences?.theme || 'dark'}`);
      
      // Métadonnées
      console.log('\n🏷️ MÉTADONNÉES:');
      console.log(`   • Source: ${user.metadata?.source || 'N/A'}`);
      console.log(`   • Référence: ${user.metadata?.referral || 'N/A'}`);
      console.log(`   • Version: ${user.metadata?.version || 'N/A'}`);
      
      // Séparateur
      console.log('\n' + '=' .repeat(60));
    });

    // 4. Statistiques globales
    console.log('\n📈 STATISTIQUES GLOBALES');
    console.log('=' .repeat(60));
    
    const totalUsers = users.length;
    const activeUsers = users.filter(u => u.isActive !== false).length;
    const suspendedUsers = users.filter(u => u.isActive === false).length;
    const adminUsers = users.filter(u => u.isAdmin === true || u.role === 'admin' || u.role === 'super_admin').length;
    const premiumUsers = users.filter(u => u.subscription === 'premium').length;
    const basicUsers = users.filter(u => u.subscription === 'basic').length;
    const freeUsers = users.filter(u => u.subscription === 'free' || !u.subscription).length;
    
    console.log(`👥 Total utilisateurs: ${totalUsers}`);
    console.log(`✅ Utilisateurs actifs: ${activeUsers} (${((activeUsers/totalUsers)*100).toFixed(1)}%)`);
    console.log(`⏸️ Utilisateurs suspendus: ${suspendedUsers} (${((suspendedUsers/totalUsers)*100).toFixed(1)}%)`);
    console.log(`👑 Administrateurs: ${adminUsers} (${((adminUsers/totalUsers)*100).toFixed(1)}%)`);
    console.log(`💎 Premium: ${premiumUsers} (${((premiumUsers/totalUsers)*100).toFixed(1)}%)`);
    console.log(`🥉 Basic: ${basicUsers} (${((basicUsers/totalUsers)*100).toFixed(1)}%)`);
    console.log(`🆓 Free: ${freeUsers} (${((freeUsers/totalUsers)*100).toFixed(1)}%)`);
    
    // 5. Distribution par segments
    console.log('\n📊 DISTRIBUTION PAR SEGMENTS');
    console.log('-'.repeat(40));
    
    const segmentCounts = {};
    users.forEach(user => {
      const segment = user.segmentation?.segment || 'non-défini';
      segmentCounts[segment] = (segmentCounts[segment] || 0) + 1;
    });
    
    Object.entries(segmentCounts).forEach(([segment, count]) => {
      console.log(`   • ${segment}: ${count} utilisateurs (${((count/totalUsers)*100).toFixed(1)}%)`);
    });
    
    // 6. Export JSON
    console.log('\n💾 EXPORT DES DONNÉES');
    console.log('=' .repeat(60));
    
    const exportData = {
      export_date: new Date().toISOString(),
      total_users: totalUsers,
      statistics: {
        active: activeUsers,
        suspended: suspendedUsers,
        admins: adminUsers,
        premium: premiumUsers,
        basic: basicUsers,
        free: freeUsers
      },
      users: users.map(user => ({
        id: user.uid || user.id,
        email: user.email || user.profile?.email,
        fullName: user.fullName || (user.profile?.firstName && user.profile?.lastName ? `${user.profile.firstName} ${user.profile.lastName}` : null),
        firstName: user.profile?.firstName,
        lastName: user.profile?.lastName,
        role: user.role,
        isAdmin: user.isAdmin,
        isActive: user.isActive,
        status: user.isActive !== false ? 'active' : 'suspended',
        segmentation: user.segmentation,
        permissions: user.permissions,
        subscription: user.subscription,
        subscriptionStatus: user.subscriptionStatus,
        createdAt: user.createdAt,
        updatedAt: user.updatedAt,
        lastLogin: user.lastLogin,
        phone: user.profile?.phone,
        address: user.profile?.address,
        city: user.profile?.city,
        country: user.profile?.country,
        preferences: user.preferences,
        metadata: user.metadata
      }))
    };
    
    console.log('📄 Données prêtes pour export JSON');
    console.log(`📊 Taille de l'export: ${JSON.stringify(exportData).length} caractères`);
    
    // Optionnel: Sauvegarder dans un fichier
    const fs = require('fs');
    const fileName = `users_export_${new Date().toISOString().split('T')[0]}.json`;
    
    try {
      fs.writeFileSync(fileName, JSON.stringify(exportData, null, 2));
      console.log(`💾 Fichier d'export créé: ${fileName}`);
    } catch (error) {
      console.log('❌ Erreur lors de la création du fichier d\'export:', error.message);
    }
    
    console.log('\n🏁 Récupération des données terminée');
    console.log('\n🌐 Accès pour consultation:');
    console.log('   • API: http://localhost:3000/api/users');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

  } catch (error) {
    console.log('❌ Erreur lors de la récupération des données:', error.message);
  }
}

getAllUsersData();
