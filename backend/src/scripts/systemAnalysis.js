require('dotenv').config();
const axios = require('axios');

const API_BASE = 'http://localhost:3000/api';
const ADMIN_TOKEN = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo';

const api = axios.create({
  baseURL: API_BASE,
  headers: { 
    'Authorization': `Bearer ${ADMIN_TOKEN}`,
    'Content-Type': 'application/json'
  },
  timeout: 10000
});

async function testEndpoint(name, url, method = 'GET', data = null) {
  try {
    const config = { method, url };
    if (data) config.data = data;
    
    const response = await api(config);
    const count = response.data.data ? 
      (Array.isArray(response.data.data) ? response.data.data.length : 'data') : 
      'success';
    
    console.log(`✅ ${name} : OK (${count})`);
    return { success: true, data: response.data };
  } catch (error) {
    console.log(`❌ ${name} : ${error.response?.data?.error?.message || error.message}`);
    return { success: false, error: error.message };
  }
}

async function runSystemAnalysis() {
  console.log('🔍 ANALYSE SYSTÈME - Plateforme FinTrace Green');
  console.log('=' .repeat(60));
  
  // Tester la santé du backend
  console.log('\n📡 TESTS API BACKEND:');
  await testEndpoint('Vérification Santé', '/health');
  
  // Tester les endpoints principaux
  console.log('\n🔐 AUTHENTIFICATION & ADMIN:');
  await testEndpoint('Liste Admins', '/admin');
  await testEndpoint('Logs Audit', '/admin/audit-logs');
  
  console.log('\n💰 TRANSACTIONS:');
  await testEndpoint('Liste Transactions', '/transactions');
  
  // Tester la création de transaction
  console.log('\n📝 CRÉATION TRANSACTION:');
  const txData = {
    userId: "system_test_user",
    title: "Transaction Test Système",
    amount: 1500,
    type: "expense",
    category: "Test",
    source: "Analyse Système"
  };
  await testEndpoint('Créer Transaction', '/transactions', 'POST', txData);
  
  // Tester les analytics (peut échouer à cause des données vides)
  console.log('\n📊 ANALYTICS:');
  await testEndpoint('Compteurs Dashboard', '/counters/dashboard');
  
  console.log('\n' + '=' .repeat(60));
  console.log('📋 ANALYSE TERMINÉE');
}

runSystemAnalysis().catch(console.error);
