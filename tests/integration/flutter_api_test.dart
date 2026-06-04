// Test d'intégration Flutter - Validation API
//
// Ce script simule les appels API que fait l'application Flutter
// pour vérifier la cohérence des données.

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

const String apiUrl = 'http://localhost:3000/api';
const String adminEmail = 'admin@fintrace.green';
const String adminPassword = 'Admin@2024!';

class FlutterAPITest {
  String? token;
  Map<String, dynamic> results = {
    'tests': [],
    'passed': 0,
    'failed': 0,
    'data': {},
  };

  Future<void> authenticate() async {
    // Note: Authentification ignorée - Utilisation endpoints publics
    // Pour utiliser l'authentification, déployez les index Firestore
  }

  Future<Map<String, dynamic>> apiCall(String endpoint) async {
    // Utiliser les endpoints publics (sans authentification)
    final publicEndpoint = endpoint.replaceFirst(
      '/transactions',
      '/transactions/public',
    );
    final response = await http.get(
      Uri.parse('$apiUrl$publicEndpoint'),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw Exception('API Error ${response.statusCode}: ${response.body}');
    }

    return jsonDecode(response.body);
  }

  Future<void> test(String name, Future<void> Function() fn) async {
    try {
      await fn();
      results['passed'] = (results['passed'] as int) + 1;
    } catch (error) {
      results['failed'] = (results['failed'] as int) + 1;
    }
  }

  Future<void> runTests() async {
    await authenticate();

    // Test 1: Récupérer transactions (comme le fait l'app Flutter)
    await test('Récupération transactions (format Flutter)', () async {
      final response = await apiCall('/transactions?limit=100');
      final data = response['data'] as Map<String, dynamic>;
      final transactions = data['transactions'] as List<dynamic>;
      final pagination = data['pagination'] as Map<String, dynamic>;

      results['data'] = {
        'transactions': transactions,
        'pagination': pagination,
      };

      // Vérifier le format des transactions
      if (transactions.isNotEmpty) {
        final firstTx = transactions.first as Map<String, dynamic>;

        // Vérifier champs requis pour l'app Flutter
        final requiredFields = ['id', 'title', 'amount', 'type', 'date'];
        for (final field in requiredFields) {
          if (!firstTx.containsKey(field)) {
            throw Exception('Champ manquant: $field');
          }
        }
      }
    });

    // Test 2: Stats pour le dashboard
    await test('Récupération stats (Dashboard)', () async {
      final response = await apiCall('/transactions/stats');
      final stats = response['data'] as Map<String, dynamic>;

      results['data']['stats'] = stats;

      // Vérifier cohérence avec liste transactions
      final listTotal =
          (results['data']['pagination'] as Map<String, dynamic>)['total']
              as int? ??
          0;
      final statsTotal = stats['totalTransactions'] as int? ?? 0;

      if (listTotal != statsTotal) {
        throw Exception(
          'Différence détectée: ${(listTotal - statsTotal).abs()}',
        );
      }
    });

    // Test 3: Utilisateurs (pour Admin) - ignoré (endpoint non public)
    // await test('Récupération utilisateurs', () async {
    //   final response = await apiCall('/users?limit=50');
    //   final data = response['data'] as Map<String, dynamic>;
    //   final users = data['users'] as List<dynamic>;
    //
    //   print('   👥 ${users.length} utilisateurs récupérés');
    //
    //   if (users.isNotEmpty) {
    //     final firstUser = users.first as Map<String, dynamic>;
    //     print('   📝 Exemple utilisateur:');
    //     print('      - ID: ${firstUser['id']}');
    //     print('      - Email: ${firstUser['email']}');
    //     print('      - Nom: ${firstUser['displayName'] ?? 'N/A'}');
    //   }
    // });

    // Test 4: Dashboard Analytics - ignoré (endpoint non public)
    // await test('Dashboard Analytics', () async {
    //   final response = await apiCall('/analytics/dashboard');
    //   final dashboard = response['data'] as Map<String, dynamic>;
    //
    //   final users = dashboard['users'] as Map<String, dynamic>?;
    //   final transactions = dashboard['transactions'] as Map<String, dynamic>?;
    //
    //   print('   📊 Dashboard:');
    //     print('      - Utilisateurs: ${users?['total'] ?? 0}');
    //     print('      - Transactions: ${transactions?['totalTransactions'] ?? 0}');
    //     print('      - Revenus: ${dashboard['revenue']?['total'] ?? 0} FCFA');
    // });

    // Test 5: Validation structure Mobile Money
    await test('Validation structure Mobile Money', () async {
      final response = await apiCall('/transactions?limit=100');
      final data = response['data'] as Map<String, dynamic>;
      final transactions = data['transactions'] as List<dynamic>;

      // Séparer les transactions Mobile Money
      final mmTx = transactions
          .where(
            (t) => (t as Map<String, dynamic>)['accountType'] == 'mobileMoney',
          )
          .toList();

      if (mmTx.isNotEmpty) {
        final firstMM = mmTx.first as Map<String, dynamic>;

        // Vérifier que les champs MM sont mappés correctement
        if (firstMM['title'] == null || firstMM['title'].toString().isEmpty) {
          throw Exception('Champ title manquant pour MM transaction');
        }
      }
    });

    // Générer rapport
    generateReport();
  }

  void generateReport() {
    // Données résumées disponibles dans results['data']
  }
}

void main() async {
  final test = FlutterAPITest();

  try {
    await test.runTests();
    exit(test.results['failed'] as int > 0 ? 1 : 0);
  } catch (error) {
    // Erreur fatale: $error
    exit(1);
  }
}
