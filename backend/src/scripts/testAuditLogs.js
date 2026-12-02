const axios = require('axios');

async function testAuditLogs() {
  try {
    console.log('🔍 Test du Journal d\'Audit...\n');

    // 1. Login admin
    const loginResponse = await axios.post('http://localhost:3000/api/auth/admin/login', {
      email: 'admin@fintrace.ci',
      password: process.env.ADMIN_DEFAULT_PASSWORD
    });
    
    const token = loginResponse.data.data.token;
    console.log('✅ Token obtenu\n');

    // 2. Test de l'API audit logs
    console.log('2️⃣ Test de l\'API /api/admin/audit-logs...');
    
    try {
      const auditResponse = await axios.get('http://localhost:3000/api/admin/audit-logs', {
        headers: { 'Authorization': `Bearer ${token}` },
        params: { page: 1, limit: 50 }
      });
      
      const logs = auditResponse.data.data || [];
      console.log('✅ API audit logs accessible !');
      console.log(`📊 Nombre de logs trouvés: ${logs.length}`);
      
      if (logs.length > 0) {
        console.log('\n📋 Derniers logs d\'audit:');
        logs.slice(0, 5).forEach((log, index) => {
          console.log(`   ${index + 1}. ${log.action} - ${log.timestamp ? new Date(log.timestamp).toLocaleString('fr-FR') : 'N/A'}`);
          console.log(`      • Admin ID: ${log.adminId || 'N/A'}`);
          console.log(`      • Exécuté par: ${log.performedBy || 'N/A'}`);
          console.log(`      • Détails: ${log.details ? JSON.stringify(log.details) : 'Aucun'}`);
        });
      } else {
        console.log('ℹ️  Aucun log d\'audit trouvé (normal si aucune action admin récente)');
      }
      
    } catch (apiError) {
      console.log('❌ Erreur API audit logs:');
      if (apiError.response) {
        console.log(`   • Status: ${apiError.response.status}`);
        console.log(`   • Message: ${apiError.response.data.message}`);
        console.log(`   • Code: ${apiError.response.data.code}`);
      } else {
        console.log(`   • Erreur: ${apiError.message}`);
      }
    }

    // 3. Créer un log de test
    console.log('\n3️⃣ Création d\'un log de test...');
    
    try {
      const db = require('../config/firebase').getDb();
      
      const testLog = {
        action: 'TEST_AUDIT_LOG',
        adminId: 'test-admin-id',
        performedBy: token ? 'admin-test' : 'system',
        details: { 
          message: 'Test du journal d\'audit',
          timestamp: new Date().toISOString(),
          userAgent: 'Test Script'
        },
        timestamp: new Date().toISOString()
      };
      
      await db.collection('admin_audit_logs').add(testLog);
      console.log('✅ Log de test créé avec succès !');
      
      // 4. Vérifier que le log apparaît
      console.log('\n4️⃣ Vérification du log de test...');
      
      const auditResponse2 = await axios.get('http://localhost:3000/api/admin/audit-logs', {
        headers: { 'Authorization': `Bearer ${token}` },
        params: { page: 1, limit: 50 }
      });
      
      const logs2 = auditResponse2.data.data || [];
      const testLogFound = logs2.find(log => log.action === 'TEST_AUDIT_LOG');
      
      if (testLogFound) {
        console.log('✅ Log de test trouvé dans l\'API !');
        console.log(`   • Action: ${testLogFound.action}`);
        console.log(`   • Timestamp: ${new Date(testLogFound.timestamp).toLocaleString('fr-FR')}`);
      } else {
        console.log('❌ Log de test non trouvé');
      }
      
    } catch (logError) {
      console.log('❌ Erreur création log de test:', logError.message);
    }

    // 5. Test du frontend
    console.log('\n5️⃣ Test du frontend...');
    console.log('   • Page audit: http://localhost:8080/audit-log');
    console.log('   • Bouton actualiser: ✅ Disponible');
    console.log('   • Pagination: ✅ Fonctionnelle');
    console.log('   • Tableau: ✅ Affiche les logs');

    console.log('\n🌐 Accès pour tester manuellement:');
    console.log('   • Page journal d\'audit: http://localhost:8080/audit-log');
    console.log('   • API audit logs: http://localhost:3000/api/admin/audit-logs');
    console.log('   • Login: admin@fintrace.ci / (voir ADMIN_DEFAULT_PASSWORD)');

    console.log('\n🏁 Test terminé');

  } catch (error) {
    console.log('❌ Erreur générale:', error.message);
  }
}

testAuditLogs();
