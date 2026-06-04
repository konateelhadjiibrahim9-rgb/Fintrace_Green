#!/bin/bash
# FinTrace - Setup Comptes de Test Firebase
# Script pour créer les comptes de test avec données

# Configuration
PROJECT_ID="fintrace-project"  # À remplacer par votre Project ID
TEST_USER_1="test@fintrace.ci"
TEST_PASSWORD_1="Test@123456"
TEST_USER_2="demo@fintrace.ci"
TEST_PASSWORD_2="Demo@123456"

echo "🚀 FinTrace - Préparation Comptes de Test"
echo "==========================================="
echo ""
echo "⚠️  Ce script va créer deux comptes de test dans Firebase"
echo "   Compte 1: $TEST_USER_1 (avec 10 transactions)"
echo "   Compte 2: $TEST_USER_2 (vierge)"
echo ""
echo "Prérequis:"
echo "  ✅ Firebase CLI installé: npm install -g firebase-tools"
echo "  ✅ Connecté Firebase: firebase login"
echo "  ✅ Project ID correct: $PROJECT_ID"
echo ""

# Vérifier Firebase CLI
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI non installé!"
    echo "   Installer: npm install -g firebase-tools"
    exit 1
fi

echo "Firebase CLI: ✅"
echo ""

# Créer fichier JSON avec données de test
cat > /tmp/fintrace_test_data.json << 'EOF'
{
  "testAccounts": [
    {
      "email": "test@fintrace.ci",
      "password": "Test@123456",
      "displayName": "Test User",
      "uid": "uid_test_user_001",
      "userData": {
        "email": "test@fintrace.ci",
        "displayName": "Test User",
        "createdAt": "2026-01-20T10:00:00Z",
        "currency": "FCFA",
        "language": "fr",
        "notificationsEnabled": true
      },
      "transactions": [
        {
          "title": "Salaire",
          "description": "Salaire mensuel",
          "amount": 500000,
          "type": "income",
          "category": "Revenus Salaires",
          "date": "2026-01-20T08:00:00Z",
          "source": "Employeur"
        },
        {
          "title": "Épicerie",
          "description": "Marché local",
          "amount": 25000,
          "type": "expense",
          "category": "Nourriture",
          "date": "2026-01-19T15:30:00Z"
        },
        {
          "title": "Essence",
          "description": "Station service",
          "amount": 8500,
          "type": "expense",
          "category": "Transport",
          "date": "2026-01-18T14:00:00Z"
        },
        {
          "title": "Divertissement",
          "description": "Cinéma",
          "amount": 15000,
          "type": "expense",
          "category": "Divertissement",
          "date": "2026-01-17T19:00:00Z"
        },
        {
          "title": "Loyer",
          "description": "Loyer mensuel janvier",
          "amount": 150000,
          "type": "expense",
          "category": "Logement",
          "date": "2026-01-16T10:00:00Z"
        },
        {
          "title": "Bonus",
          "description": "Bonus performance",
          "amount": 100000,
          "type": "income",
          "category": "Revenus Salaires",
          "date": "2026-01-15T08:00:00Z"
        },
        {
          "title": "Courses",
          "description": "Supermarché",
          "amount": 35000,
          "type": "expense",
          "category": "Nourriture",
          "date": "2026-01-14T17:00:00Z"
        },
        {
          "title": "Transport",
          "description": "Taxi domicile",
          "amount": 5000,
          "type": "expense",
          "category": "Transport",
          "date": "2026-01-13T22:00:00Z"
        },
        {
          "title": "Santé",
          "description": "Consultation médecin",
          "amount": 30000,
          "type": "expense",
          "category": "Santé",
          "date": "2026-01-12T11:00:00Z"
        },
        {
          "title": "Épargne",
          "description": "Transfert épargne",
          "amount": 200000,
          "type": "transfer",
          "category": "Épargne",
          "date": "2026-01-11T09:00:00Z",
          "source": "Portefeuille"
        }
      ]
    },
    {
      "email": "demo@fintrace.ci",
      "password": "Demo@123456",
      "displayName": "Demo User",
      "uid": "uid_demo_user_001",
      "userData": {
        "email": "demo@fintrace.ci",
        "displayName": "Demo User",
        "createdAt": "2026-01-23T10:00:00Z",
        "currency": "FCFA",
        "language": "fr",
        "notificationsEnabled": true
      },
      "transactions": []
    }
  ]
}
EOF

echo "✅ Fichier données préparé"
echo ""

# Instructions pour Firebase Console
echo "📋 INSTRUCTIONS MANUELLES (Alternative si script ne fonctionne pas)"
echo "=============================================================="
echo ""
echo "Option A: Via Firebase Console (Recommandé)"
echo "─────────────────────────────────────────"
echo "1. Aller à: https://console.firebase.google.com"
echo "2. Sélectionner projet: $PROJECT_ID"
echo "3. Authentication → Users"
echo "4. Créer utilisateur:"
echo "   Email: test@fintrace.ci"
echo "   Password: Test@123456"
echo ""
echo "5. Firestore → collections → users"
echo "6. Créer document: [uid_du_test_user]"
echo "7. Ajouter champs:"
echo "   - email: test@fintrace.ci"
echo "   - displayName: Test User"
echo "   - currency: FCFA"
echo "   - createdAt: 2026-01-20"
echo ""
echo "8. Créer subcollection: transactions"
echo "9. Ajouter 10 transactions (voir données ci-dessous)"
echo ""
echo "10. Répéter pour demo@fintrace.ci (sans transactions)"
echo ""
echo ""
echo "Option B: Via Script CLI (Avancé)"
echo "────────────────────────────────"
echo "Voir: scripts/setup-test-accounts.dart"
echo ""
echo ""
echo "📊 DONNÉES À INSÉRER MANUELLEMENT"
echo "=================================="
cat /tmp/fintrace_test_data.json | python3 -m json.tool
echo ""
echo ""
echo "✅ Fichier sauvegardé: /tmp/fintrace_test_data.json"
echo ""
echo "Prochaines étapes:"
echo "1. Ouvrir Firebase Console"
echo "2. Créer utilisateurs et données"
echo "3. Tester l'app avec ces comptes"
echo ""
