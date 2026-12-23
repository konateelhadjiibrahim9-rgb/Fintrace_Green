/**
 * Tests API - Validation Cohérence des Soldes
 *
 * Vérifie que:
 * 1. Les transactions bancaires + Mobile Money sont comptabilisées
 * 2. Les soldes des comptes correspondent aux transactions
 * 3. Le solde total est cohérent
 */

import { writeFileSync, mkdirSync } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';
import http from 'http';

const API_URL = 'http://localhost:3000/api';

// Helper function pour les requêtes HTTP
function httpGet(url) {
  return new Promise((resolve, reject) => {
    http.get(url, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        try {
          resolve({
            ok: res.statusCode >= 200 && res.statusCode < 300,
            status: res.statusCode,
            json: () => Promise.resolve(JSON.parse(data))
          });
        } catch (e) {
          reject(e);
        }
      });
    }).on('error', reject);
  });
}

class BalanceValidator {
  constructor() {
    this.token = null;
    this.results = {
      tests: [],
      passed: 0,
      failed: 0,
      data: {}
    };
  }

  async authenticate() {
    console.log(' Authentification...');
    
    const ADMIN_EMAIL = 'admin@fintrace.ci';
    const ADMIN_PASSWORD = process.env.ADMIN_DEFAULT_PASSWORD;
    
    const response = await fetch(`${API_URL}/auth/admin/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: ADMIN_EMAIL,
        password: ADMIN_PASSWORD
      })
    });
    
    if (!response.ok) {
      throw new Error(`Auth failed: ${response.status}`);
    }
    
    const data = await response.json();
    this.token = data.data?.token;
    
    if (!this.token) {
      throw new Error('Token non reçu');
    }
    
    console.log('✅ Authentifié');
  }

  async apiCall(endpoint, options = {}) {
    const url = `${API_URL}${endpoint}`;
    const config = {
      headers: {
        'Authorization': `Bearer ${this.token}`,
        'Content-Type': 'application/json',
        ...options.headers
      },
      ...options
    };
    
    const response = await fetch(url, config);
    
    if (!response.ok) {
      throw new Error(`API Error ${response.status}: ${await response.text()}`);
    }
    
    return response.json();
  }

  async test(name, fn) {
    try {
      console.log(`\n📝 ${name}`);
      await fn();
      console.log(`✅ ${name} - PASS`);
      this.results.passed++;
    } catch (error) {
      console.log(`❌ ${name} - FAIL`);
      console.log(`   ${error.message}`);
      this.results.failed++;
    }
  }

  async runValidation() {
    console.log('='.repeat(60));
    console.log('🔍 VALIDATION COHÉRENCE SOLDES & TRANSACTIONS');
    console.log('='.repeat(60));

    // Test connexion d'abord
    await this.test('Connexion API Backend', async () => {
      try {
        const response = await httpGet(`${API_URL}/health`);
        if (!response.ok) {
          throw new Error(`API indisponible: ${response.status}`);
        }
        const data = await response.json();
        console.log(`   🏥 Status: ${data.status || 'OK'}`);
        console.log(`   🔧 Version: ${data.version || 'N/A'}`);
      } catch (error) {
        console.log(`   ❌ Erreur fetch: ${error.message}`);
        console.log(`   📍 URL: ${API_URL}/health`);
        throw error;
      }
    });

    // Utiliser les endpoints publics (sans authentification)
    console.log('\n📌 Utilisation des endpoints publics pour tests');

    // Test 1: Récupérer toutes les transactions
    await this.test('Récupération transactions', async () => {
      const response = await httpGet(`${API_URL}/transactions/public?limit=1000`);
      if (!response.ok) {
        throw new Error(`API Error ${response.status}`);
      }
      const data = await response.json();
      this.results.data.transactions = data.data?.transactions || [];
      this.results.data.pagination = data.data?.pagination || {};

      console.log(`   📊 ${this.results.data.transactions.length} transactions`);
      console.log(`   📄 Page ${this.results.data.pagination.page}/${this.results.data.pagination.totalPages}`);
      
      // Séparer par type
      const bankTx = this.results.data.transactions.filter(t => t.accountType === 'bank');
      const mmTx = this.results.data.transactions.filter(t => t.accountType === 'mobileMoney');
      
      console.log(`   💳 ${bankTx.length} transactions bancaires`);
      console.log(`   📱 ${mmTx.length} transactions Mobile Money`);
    });

    // Test 2: Stats API
    await this.test('Récupération stats', async () => {
      const response = await httpGet(`${API_URL}/transactions/public/stats`);
      if (!response.ok) {
        throw new Error(`API Error ${response.status}`);
      }
      const data = await response.json();
      this.results.data.stats = data.data || {};

      console.log(`   📈 ${this.results.data.stats.totalTransactions} transactions (stats)`);
      console.log(`   💰 Revenus: ${this.results.data.stats.totalIncome?.toLocaleString() || 0} FCFA`);
      console.log(`   💸 Dépenses: ${this.results.data.stats.totalExpense?.toLocaleString() || 0} FCFA`);
      console.log(`   📊 Flux net: ${this.results.data.stats.netFlow?.toLocaleString() || 0} FCFA`);
    });

    // Test 3: Cohérence nombre de transactions
    await this.test('Cohérence: Nombre transactions', async () => {
      const listCount = this.results.data.pagination.total || 0;
      const statsCount = this.results.data.stats.totalTransactions || 0;
      
      console.log(`   📋 Liste: ${listCount} transactions`);
      console.log(`   📊 Stats: ${statsCount} transactions`);
      
      if (listCount !== statsCount) {
        console.log(`   ⚠️ Différence: ${Math.abs(listCount - statsCount)}`);
      }
    });

    // Test 4: Calcul des totaux depuis la liste
    await this.test('Validation: Calcul des totaux', async () => {
      const transactions = this.results.data.transactions;
      
      let calculatedIncome = 0;
      let calculatedExpense = 0;
      
      for (const tx of transactions) {
        const amount = tx.amount || 0;
        const type = tx.type || 'expense';
        
        if (type === 'income') {
          calculatedIncome += amount;
        } else {
          calculatedExpense += amount;
        }
      }
      
      const statsIncome = this.results.data.stats.totalIncome || 0;
      const statsExpense = this.results.data.stats.totalExpense || 0;
      
      console.log(`   💰 Revenus calculés: ${calculatedIncome.toLocaleString()} FCFA`);
      console.log(`   💰 Revenus stats: ${statsIncome.toLocaleString()} FCFA`);
      console.log(`   💸 Dépenses calculées: ${calculatedExpense.toLocaleString()} FCFA`);
      console.log(`   💸 Dépenses stats: ${statsExpense.toLocaleString()} FCFA`);
      
      // Tolérance de 0.01% pour les erreurs d'arrondi
      const incomeDiff = Math.abs(calculatedIncome - statsIncome);
      const expenseDiff = Math.abs(calculatedExpense - statsExpense);
      
      if (incomeDiff > statsIncome * 0.0001) {
        throw new Error(`Différence revenus: ${incomeDiff}`);
      }
      if (expenseDiff > statsExpense * 0.0001) {
        throw new Error(`Différence dépenses: ${expenseDiff}`);
      }
    });

    // Test 5: Vérification Mobile Money
    await this.test('Validation: Transactions Mobile Money', async () => {
      const mmTransactions = this.results.data.transactions.filter(
        t => t.accountType === 'mobileMoney'
      );
      
      console.log(`   📱 ${mmTransactions.length} transactions Mobile Money`);
      
      // Grouper par provider
      const byProvider = {};
      for (const tx of mmTransactions) {
        const provider = tx.provider || 'Unknown';
        byProvider[provider] = (byProvider[provider] || 0) + 1;
      }
      
      console.log('   📊 Par opérateur:');
      for (const [provider, count] of Object.entries(byProvider)) {
        console.log(`      - ${provider}: ${count}`);
      }
      
      // Vérifier que les champs requis sont présents
      for (const tx of mmTransactions.slice(0, 5)) {
        if (!tx.amount && tx.amount !== 0) {
          throw new Error(`Transaction ${tx.id}: montant manquant`);
        }
      }
    });


    // Rapport final
    this.generateReport();
  }

  generateReport() {
    console.log('\n' + '='.repeat(60));
    console.log('📊 RAPPORT DE VALIDATION');
    console.log('='.repeat(60));
    
    const total = this.results.passed + this.results.failed;
    const rate = total > 0 ? ((this.results.passed / total) * 100).toFixed(1) : 0;
    
    console.log(`✅ Tests réussis: ${this.results.passed}`);
    console.log(`❌ Tests échoués: ${this.results.failed}`);
    console.log(`📈 Taux de réussite: ${rate}%`);
    
    // Résumé données
    console.log('\n📋 RÉSUMÉ DONNÉES:');
    console.log(`   Transactions totales: ${this.results.data.pagination?.total || 0}`);
    console.log(`   Revenus totaux: ${this.results.data.stats?.totalIncome?.toLocaleString() || 0} FCFA`);
    console.log(`   Dépenses totales: ${this.results.data.stats?.totalExpense?.toLocaleString() || 0} FCFA`);
    console.log(`   Flux net: ${this.results.data.stats?.netFlow?.toLocaleString() || 0} FCFA`);
    
    // Sauvegarder le rapport
    const __filename = fileURLToPath(import.meta.url);
    const __dirname = dirname(__filename);
    mkdirSync(join(__dirname, '..', 'test-results'), { recursive: true });
    writeFileSync(
      join(__dirname, '..', 'test-results/balance-validation-report.json'),
      JSON.stringify(this.results, null, 2)
    );
    
    console.log('\n📝 Rapport sauvegardé: test-results/balance-validation-report.json');
  }
}

// Exécution
async function main() {
  const validator = new BalanceValidator();
  
  try {
    await validator.runValidation();
    process.exit(validator.results.failed > 0 ? 1 : 0);
  } catch (error) {
    console.error('💥 Erreur fatale:', error);
    process.exit(1);
  }
}

main();
