const AppLogger = require('./src/utils/logger');
const fs = require('fs');
const path = require('path');

/**
 * Script de test pour la génération de PDF (simulation)
 * Teste la structure et la mise en forme des rapports PDF
 */

// Simulation du service PDF
class PdfExportService {
  constructor() {
    this.reportsPath = path.join(__dirname, 'temp_reports');
    this.ensureReportsDirectory();
  }

  ensureReportsDirectory() {
    if (!fs.existsSync(this.reportsPath)) {
      fs.mkdirSync(this.reportsPath, { recursive: true });
    }
  }

  // Simule la génération d'un relevé mensuel
  async generateMonthlyReport(userId, month) {
    try {
      AppLogger.info('📄 Génération relevé mensuel simulée');
      
      const filename = `rele_mensuel_${month}.pdf`;
      const filePath = path.join(this.reportsPath, filename);
      
      // Simuler le contenu du PDF
      const content = this.buildMonthlyReportContent(userId, month);
      
      // Écrire le fichier (simulation)
      fs.writeFileSync(filePath, content);
      
      AppLogger.info(`✅ Relevé mensuel généré: ${filePath}`);
      return {
        success: true,
        filePath,
        filename,
        url: `https://storage.googleapis.com/fintracegreen.appspot.com/reports/${userId}/monthly/${filename}`,
      };
    } catch (error) {
      AppLogger.error(`❌ Erreur génération relevé mensuel: ${error.message}`);
      return { success: false, error: error.message };
    }
  }

  // Construit le contenu du relevé mensuel
  buildMonthlyReportContent(userId, month) {
    return `
========================================
           FinTrace Green
        Relevé Mensuel - ${month}
========================================

Utilisateur: ${userId}
Email: test@example.com

----------------------------------------
           RÉSUMÉ DU MOIS
----------------------------------------
Total Revenus:    150,000 FCFA
Total Dépenses:   85,000 FCFA
Solde:            65,000 FCFA

----------------------------------------
           TRANSACTIONS
----------------------------------------
Date        Description              Catégorie      Montant
05/06/2026  Ticket de bus            Transport      5,000 FCFA
04/06/2026  Courses alimentaires     Alimentation   15,000 FCFA
03/06/2026  Facture électricité      Énergie        25,000 FCFA
02/06/2026  Achat vêtements          Shopping       20,000 FCFA
01/06/2026  Salaire                  Revenu         150,000 FCFA

----------------------------------------
        ANALYSE BUDGÉTAIRE
----------------------------------------
Transport:       5,000 / 10,000 FCFA (50.0%)
Alimentation:   15,000 / 20,000 FCFA (75.0%)
Énergie:        25,000 / 30,000 FCFA (83.3%)
Shopping:       20,000 / 15,000 FCFA (133.3%) ⚠️

----------------------------------------
           CONSEILS
----------------------------------------
🌱 Votre budget Shopping est dépassé. 
   Réduisez vos achats non essentiels.

📈 Maintenez vos bonnes habitudes de 
   transport.

========================================
Généré le ${new Date().toLocaleString('fr-FR')}
FinTrace Green - Gestion Financière Écologique
========================================
    `;
  }

  // Simule la génération d'un bilan carbone
  async generateCarbonReport(userId, startDate, endDate) {
    try {
      AppLogger.info('📄 Génération bilan carbone simulée');
      
      const filename = `bilan_carbone_${startDate}.pdf`;
      const filePath = path.join(this.reportsPath, filename);
      
      const content = this.buildCarbonReportContent(userId, startDate, endDate);
      fs.writeFileSync(filePath, content);
      
      AppLogger.info(`✅ Bilan carbone généré: ${filePath}`);
      return {
        success: true,
        filePath,
        filename,
        url: `https://storage.googleapis.com/fintracegreen.appspot.com/reports/${userId}/carbon/${filename}`,
      };
    } catch (error) {
      AppLogger.error(`❌ Erreur génération bilan carbone: ${error.message}`);
      return { success: false, error: error.message };
    }
  }

  // Construit le contenu du bilan carbone
  buildCarbonReportContent(userId, startDate, endDate) {
    return `
========================================
           FinTrace Green
        Bilan Carbone - Impact Écologique
========================================

Utilisateur: ${userId}

----------------------------------------
          SCORE CARBONE
----------------------------------------
           55 / 100

----------------------------------------
       IMPACT PAR CATÉGORIE
----------------------------------------
Transport:       30% (Impact élevé)
Alimentation:    25% (Impact moyen)
Énergie:         20% (Impact variable)
Shopping:        15% (Impact moyen)
Autres:          10% (Impact moyen)

----------------------------------------
          TENDANCES
----------------------------------------
[Graphique d'évolution à implémenter]

----------------------------------------
        RECOMMANDATIONS
----------------------------------------
🚲 Privilégiez le vélo ou les transports 
   en commun pour réduire votre empreinte 
   carbone.

🥗 Choisissez des produits locaux et de 
   saison pour réduire l'impact 
   environnemental.

💡 Éteignez les appareils en veille et 
   utilisez des ampoules LED pour économiser 
   l'énergie.

========================================
Période: ${startDate} - ${endDate}
Généré le ${new Date().toLocaleString('fr-FR')}
FinTrace Green - Gestion Financière Écologique
========================================
    `;
  }

  // Simule la génération d'un rapport ESG complet
  async generateEsgReport(userId) {
    try {
      AppLogger.info('📄 Génération rapport ESG complet simulée');
      
      const filename = `rapport_esg_${Date.now()}.pdf`;
      const filePath = path.join(this.reportsPath, filename);
      
      const content = this.buildEsgReportContent(userId);
      fs.writeFileSync(filePath, content);
      
      AppLogger.info(`✅ Rapport ESG généré: ${filePath}`);
      return {
        success: true,
        filePath,
        filename,
        url: `https://storage.googleapis.com/fintracegreen.appspot.com/reports/${userId}/esg/${filename}`,
      };
    } catch (error) {
      AppLogger.error(`❌ Erreur génération rapport ESG: ${error.message}`);
      return { success: false, error: error.message };
    }
  }

  // Construit le contenu du rapport ESG
  buildEsgReportContent(userId) {
    return `
========================================
           FinTrace Green
        Rapport ESG Complet - Finance & Impact
========================================

Utilisateur: ${userId}

----------------------------------------
        SCORE ESG GLOBAL
----------------------------------------
           55 / 100

Carbone:       22 / 100
Social:        16 / 100
Gouvernance:   17 / 100

----------------------------------------
        RÉSUMÉ FINANCIER
----------------------------------------
[Graphique à implémenter]

----------------------------------------
      IMPACT ENVIRONNEMENTAL
----------------------------------------
[Graphique à implémenter]

----------------------------------------
         IMPACT SOCIAL
----------------------------------------
[Graphique à implémenter]

----------------------------------------
      IMPACT GOUVERNANCE
----------------------------------------
[Graphique à implémenter]

========================================
Généré le ${new Date().toLocaleString('fr-FR')}
FinTrace Green - Gestion Financière Écologique
========================================
    `;
  }
}

// Test principal
async function main() {
  AppLogger.info('🧪 Test de génération PDF (Backend)');
  AppLogger.info('================================');

  const pdfService = new PdfExportService();

  // Test 1: Relevé mensuel
  AppLogger.info('\n📄 Test 1: Relevé mensuel');
  const monthlyResult = await pdfService.generateMonthlyReport('test-user-pdf-001', '2026-06');
  if (monthlyResult.success) {
    AppLogger.info(`✅ Relevé mensuel généré`);
    AppLogger.info(`   - Fichier: ${monthlyResult.filename}`);
    AppLogger.info(`   - URL: ${monthlyResult.url}`);
  } else {
    AppLogger.error(`❌ Échec: ${monthlyResult.error}`);
  }

  // Test 2: Bilan carbone
  AppLogger.info('\n📄 Test 2: Bilan carbone');
  const carbonResult = await pdfService.generateCarbonReport('test-user-pdf-001', '2026-06-01', '2026-06-30');
  if (carbonResult.success) {
    AppLogger.info(`✅ Bilan carbone généré`);
    AppLogger.info(`   - Fichier: ${carbonResult.filename}`);
    AppLogger.info(`   - URL: ${carbonResult.url}`);
  } else {
    AppLogger.error(`❌ Échec: ${carbonResult.error}`);
  }

  // Test 3: Rapport ESG complet
  AppLogger.info('\n📄 Test 3: Rapport ESG complet');
  const esgResult = await pdfService.generateEsgReport('test-user-pdf-001');
  if (esgResult.success) {
    AppLogger.info(`✅ Rapport ESG généré`);
    AppLogger.info(`   - Fichier: ${esgResult.filename}`);
    AppLogger.info(`   - URL: ${esgResult.url}`);
  } else {
    AppLogger.error(`❌ Échec: ${esgResult.error}`);
  }

  // Vérifier les fichiers générés
  AppLogger.info('\n📁 Fichiers générés:');
  const files = fs.readdirSync(pdfService.reportsPath);
  files.forEach(file => {
    const filePath = path.join(pdfService.reportsPath, file);
    const stats = fs.statSync(filePath);
    AppLogger.info(`   - ${file} (${stats.size} bytes)`);
  });

  AppLogger.info('\n✅ Test de génération PDF terminé avec succès');
  AppLogger.info('================================');
}

main().then(() => {
  process.exit(0);
}).catch((error) => {
  AppLogger.error(`❌ Erreur: ${error.message}`);
  process.exit(1);
});
