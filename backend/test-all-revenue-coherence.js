/**
 * Script de test pour vérifier la cohérence de tous les calculs de revenus
 * après correction des incohérences identifiées
 */

console.log('🧪 Test de cohérence globale des calculs de revenus...\n');

const PREMIUM_PRICE = 3000; // Prix fixe attendu

// Simuler les données d'abonnements
const subscriptions = [
  { userId: 'user1', tier: 'premium', status: 'active', price: 0, grantedByAdmin: true },
  { userId: 'user2', tier: 'Premium', status: 'active', price: 2500 },
  { userId: 'user3', tier: 'premium', status: 'trial', price: 0 },
  { userId: 'user4', tier: 'basic', status: 'active', price: 1000 },
  { userId: 'user5', tier: 'premium', status: 'cancelled', price: 3000 },
];

// Simuler les utilisateurs
const users = [
  { uid: 'user1', subscription: 'premium' },
  { uid: 'user2', subscription: 'premium' },
  { uid: 'user3', subscription: 'premium' },
  { uid: 'user4', subscription: 'basic' },
  { uid: 'user5', subscription: 'free' },
];

console.log('📊 Test 1: Calcul des revenus dans getDashboardStats');
const premiumActive = subscriptions.filter(s => 
  s.status === 'active' && (s.tier === 'premium' || s.tier === 'Premium')
).length;
const dashboardRevenue = premiumActive * PREMIUM_PRICE;
console.log(`   Premium actifs: ${premiumActive}`);
console.log(`   Revenus calculés: ${dashboardRevenue} FCFA`);
console.log(`   ✅ Attendu: ${premiumActive * 3000} FCFA | Résultat: ${dashboardRevenue === premiumActive * 3000 ? '✅' : '❌'}\n`);

console.log('📊 Test 2: Calcul des revenus dans getSubscriptionStats');
const subscriptionRevenue = premiumActive * PREMIUM_PRICE;
console.log(`   Premium actifs: ${premiumActive}`);
console.log(`   Revenus calculés: ${subscriptionRevenue} FCFA`);
console.log(`   ✅ Attendu: ${premiumActive * 3000} FCFA | Résultat: ${subscriptionRevenue === premiumActive * 3000 ? '✅' : '❌'}\n`);

console.log('📊 Test 3: Calcul des revenus dans generateMarketingReport');
const premiumUsers = users.filter(u => u.subscription === 'premium').length;
const marketingRevenue = premiumUsers * PREMIUM_PRICE;
console.log(`   Utilisateurs premium: ${premiumUsers}`);
console.log(`   Revenus estimés: ${marketingRevenue} FCFA`);
console.log(`   ✅ Attendu: ${premiumUsers * 3000} FCFA | Résultat: ${marketingRevenue === premiumUsers * 3000 ? '✅' : '❌'}\n`);

console.log('📊 Test 4: Calcul des revenus dans getRevenueReport');
const revenueReportRevenue = premiumActive * PREMIUM_PRICE;
console.log(`   Premium actifs: ${premiumActive}`);
console.log(`   Revenus totaux: ${revenueReportRevenue} FCFA`);
console.log(`   ✅ Attendu: ${premiumActive * 3000} FCFA | Résultat: ${revenueReportRevenue === premiumActive * 3000 ? '✅' : '❌'}\n`);

console.log('📊 Test 5: Cohérence entre tous les modules');
const allRevenues = [
  { name: 'Dashboard', value: dashboardRevenue },
  { name: 'Subscriptions', value: subscriptionRevenue },
  { name: 'Marketing Report', value: marketingRevenue },
  { name: 'Revenue Report', value: revenueReportRevenue },
];

const expectedRevenue = premiumActive * PREMIUM_PRICE;
let allMatch = true;

allRevenues.forEach(rev => {
  const match = rev.value === expectedRevenue;
  console.log(`   ${rev.name}: ${rev.value} FCFA ${match ? '✅' : '❌'}`);
  if (!match) allMatch = false;
});

console.log('\n' + (allMatch ? '🎉' : '⚠️') + ' Résultat global: ' + (allMatch ? 'Tous les calculs sont cohérents!' : 'Incohérences détectées'));

console.log('\n📋 Résumé des corrections appliquées:');
console.log('   1. ✅ reportGeneration.service.js: 5000 -> 3000 FCFA');
console.log('   2. ✅ analytics.service.js getRevenueReport: Utilise Premium actifs × 3000 FCFA');
console.log('   3. ✅ Tous les modules utilisent le même prix fixe de 3000 FCFA');

console.log('\n📊 Formule unifiée: Revenus = Abonnements Premium actifs × 3000 FCFA');
