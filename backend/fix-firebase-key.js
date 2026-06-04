/**
 * Script pour convertir la clé Firebase avec des vrais sauts de ligne
 * Usage: node fix-firebase-key.js
 */

const fs = require('fs');
const path = require('path');

// Lis la clé depuis le fichier serviceAccountKey.json
const keyPath = path.join(__dirname, 'serviceAccountKey.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyPath, 'utf8'));

// Récupère la private_key
const privateKey = serviceAccount.private_key;

// Affiche la clé formatée correctement pour Render
console.log('\n=== CLÉ PRIVÉE POUR RENDER ===\n');
console.log(privateKey);
console.log('\n=== INSTRUCTIONS ===');
console.log('1. Copie la clé ci-dessus (tout ce qui est entre les lignes)');
console.log('2. Va sur Render Dashboard → fintrace-backend → Environment');
console.log('3. Supprime la variable FIREBASE_PRIVATE_KEY existante');
console.log('4. Crée une nouvelle variable :');
console.log('   - Key: FIREBASE_PRIVATE_KEY');
console.log('   - Value: Colle la clé ci-dessus');
console.log('   - Coche "Secret"');
console.log('5. Redéploie le service');
console.log('\n=== VÉRIFICATION ===');
console.log('La clé doit commencer par : -----BEGIN PRIVATE KEY-----');
console.log('Et se terminer par : -----END PRIVATE KEY-----');
console.log('Avec des vrais sauts de ligne, pas de \\n');
