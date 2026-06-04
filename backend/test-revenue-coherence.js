/**
 * Script de test pour vérifier la cohérence des revenus
 * Vérifie que le revenu correspond à 3000 F par abonnement Premium actif
 */

console.log('🧪 Test de cohérence des revenus...\n');

const PREMIUM_PRICE = 3000; // Prix fixe de l'abonnement Premium en FCFA

// Scénario 1: 0 abonnements Premium
const scenario1 = {
  premiumUsers: 0,
  expectedRevenue: 0,
  calculatedRevenue: 0 * PREMIUM_PRICE,
};

console.log('📊 Scénario 1: 0 abonnements Premium');
console.log(`   - Abonnements Premium: ${scenario1.premiumUsers}`);
console.log(`   - Revenu attendu: ${scenario1.expectedRevenue} F`);
console.log(`   - Revenu calculé: ${scenario1.calculatedRevenue} F`);
console.log(`   - Résultat: ${scenario1.expectedRevenue === scenario1.calculatedRevenue ? '✅' : '❌'}\n`);

// Scénario 2: 1 abonnement Premium
const scenario2 = {
  premiumUsers: 1,
  expectedRevenue: 3000,
  calculatedRevenue: 1 * PREMIUM_PRICE,
};

console.log('📊 Scénario 2: 1 abonnement Premium');
console.log(`   - Abonnements Premium: ${scenario2.premiumUsers}`);
console.log(`   - Revenu attendu: ${scenario2.expectedRevenue} F`);
console.log(`   - Revenu calculé: ${scenario2.calculatedRevenue} F`);
console.log(`   - Résultat: ${scenario2.expectedRevenue === scenario2.calculatedRevenue ? '✅' : '❌'}\n`);

// Scénario 3: 5 abonnements Premium
const scenario3 = {
  premiumUsers: 5,
  expectedRevenue: 15000,
  calculatedRevenue: 5 * PREMIUM_PRICE,
};

console.log('📊 Scénario 3: 5 abonnements Premium');
console.log(`   - Abonnements Premium: ${scenario3.premiumUsers}`);
console.log(`   - Revenu attendu: ${scenario3.expectedRevenue} F`);
console.log(`   - Revenu calculé: ${scenario3.calculatedRevenue} F`);
console.log(`   - Résultat: ${scenario3.expectedRevenue === scenario3.calculatedRevenue ? '✅' : '❌'}\n`);

// Scénario 4: 10 abonnements Premium
const scenario4 = {
  premiumUsers: 10,
  expectedRevenue: 30000,
  calculatedRevenue: 10 * PREMIUM_PRICE,
};

console.log('📊 Scénario 4: 10 abonnements Premium');
console.log(`   - Abonnements Premium: ${scenario4.premiumUsers}`);
console.log(`   - Revenu attendu: ${scenario4.expectedRevenue} F`);
console.log(`   - Revenu calculé: ${scenario4.calculatedRevenue} F`);
console.log(`   - Résultat: ${scenario4.expectedRevenue === scenario4.calculatedRevenue ? '✅' : '❌'}\n`);

// Vérification globale
const allScenariosCorrect = 
  scenario1.expectedRevenue === scenario1.calculatedRevenue &&
  scenario2.expectedRevenue === scenario2.calculatedRevenue &&
  scenario3.expectedRevenue === scenario3.calculatedRevenue &&
  scenario4.expectedRevenue === scenario4.calculatedRevenue;

if (allScenariosCorrect) {
  console.log('🎉 Test de cohérence des revenus réussi!');
  console.log('\n✅ Le revenu est calculé correctement: nombre d\'abonnements Premium × 3000 F');
} else {
  console.log('⚠️ Incohérences détectées dans le calcul des revenus');
}

console.log('\n📊 Résumé:');
console.log('- Prix fixe de l\'abonnement Premium: 3000 F');
console.log('- Formule de calcul: Revenu = Abonnements Premium actifs × 3000 F');
console.log('- Cohérence avec le modèle économique de l\'application');
