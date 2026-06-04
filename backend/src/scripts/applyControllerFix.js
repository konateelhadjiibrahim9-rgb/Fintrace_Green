
// Script pour remplacer le contrôleur et ajouter les routes
const fs = require('fs');
const path = require('path');

async function applyFix() {
  try {
    console.log('🔧 Application du fix du tableau de bord...');
    
    // 1. Backup du contrôleur actuel
    const currentController = path.join(__dirname, '../controllers/analyticsControllerSimple.js');
    const backupController = path.join(__dirname, '../controllers/analyticsControllerSimple.backup.js');
    
    if (fs.existsSync(currentController)) {
      fs.copyFileSync(currentController, backupController);
      console.log('✅ Contrôleur actuel sauvegardé');
    }
    
    // 2. Remplacement par le contrôleur automatique
    const autoController = path.join(__dirname, '../controllers/analyticsControllerAuto.js');
    if (fs.existsSync(autoController)) {
      fs.copyFileSync(autoController, currentController);
      console.log('✅ Contrôleur automatique installé');
    }
    
    // 3. Ajout des routes dans app.js
    const appPath = path.join(__dirname, '../app.js');
    if (fs.existsSync(appPath)) {
      let appContent = fs.readFileSync(appPath, 'utf8');
      
      // Ajouter les routes des compteurs
      if (!appContent.includes('counters.routes')) {
        const routesToAdd = '\n// Routes des compteurs\nconst countersRoutes = require(\'./routes/counters.routes\');\napp.use(\'/api/counters\', countersRoutes);\n';
        
        // Trouver où insérer les routes (après les autres routes)
        const insertPosition = appContent.lastIndexOf('app.use');
        const insertAfter = appContent.indexOf('\n', insertPosition) + 1;
        
        appContent = appContent.slice(0, insertAfter) + routesToAdd + appContent.slice(insertAfter);
        
        fs.writeFileSync(appPath, appContent);
        console.log('✅ Routes des compteurs ajoutées');
      }
    }
    
    console.log('✅ Fix appliqué avec succès');
    console.log('🔄 Redémarrez le backend: npm run dev');
    
  } catch (error) {
    console.error('❌ Erreur:', error.message);
  }
}

applyFix();
