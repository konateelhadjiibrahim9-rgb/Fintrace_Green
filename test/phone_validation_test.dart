// Tests fonctionnels pour la validation du numero de telephone ivoirien
// Fichier: test/phone_validation_test.dart

import 'package:flutter_test/flutter_test.dart';

// Simulation de la logique de validation du PhoneAuthScreen
String? validatePhoneNumber(String? number, String countryISOCode) {
  if (number == null || number.isEmpty) {
    return 'Entrez un numero de telephone';
  }

  // Validation specifique pour Cote d'Ivoire (+225)
  if (countryISOCode == 'CI') {
    // Nettoyage: retirer code pays, espaces, et tous caracteres non numeriques
    final cleaned = number.replaceAll('+225', '').replaceAll(RegExp(r'[^0-9]'), '');

    // Accepter exactement 10 chiffres pour format mobile ivoirien standard
    if (cleaned.length != 10) {
      return 'Numero invalide (10 chiffres requis pour mobile CI)';
    }
  }

  return null;
}

void main() {
  group('Validation Numero Telephone Cote d\'Ivoire', () {
    
    // ============================================
    // TESTS FONCTIONNELS - NUMEROS VALIDES
    // ============================================
    
    test('Numero standard 10 chiffres - 0554047121', () {
      final result = validatePhoneNumber('+2250554047121', 'CI');
      expect(result, isNull);
    });

    test('Numero Orange 10 chiffres - 0712345678', () {
      final result = validatePhoneNumber('+2250712345678', 'CI');
      expect(result, isNull);
    });

    test('Numero MTN 10 chiffres - 0507070707', () {
      final result = validatePhoneNumber('+2250507070707', 'CI');
      expect(result, isNull);
    });

    test('Numero avec espaces - 05 54 04 71 21', () {
      final result = validatePhoneNumber('+22505 54 04 71 21', 'CI');
      expect(result, isNull);
    });

    test('Numero format standard - 0123456789', () {
      final result = validatePhoneNumber('+2250123456789', 'CI');
      expect(result, isNull);
    });

    // ============================================
    // TESTS FONCTIONNELS - NUMEROS INVALIDES
    // ============================================

    test('Numero vide - null', () {
      final result = validatePhoneNumber(null, 'CI');
      expect(result, equals('Entrez un numero de telephone'));
    });

    test('Numero vide - chaine vide', () {
      final result = validatePhoneNumber('', 'CI');
      expect(result, equals('Entrez un numero de telephone'));
    });

    test('Numero trop court - 9 chiffres', () {
      final result = validatePhoneNumber('+225055404712', 'CI');
      expect(result, equals('Numero invalide (10 chiffres requis pour mobile CI)'));
    });

    test('Numero trop court - 8 chiffres', () {
      final result = validatePhoneNumber('+22505540471', 'CI');
      expect(result, equals('Numero invalide (10 chiffres requis pour mobile CI)'));
    });

    test('Numero trop long - 11 chiffres', () {
      final result = validatePhoneNumber('+22505540471211', 'CI');
      expect(result, equals('Numero invalide (10 chiffres requis pour mobile CI)'));
    });

    test('Numero trop long - 12 chiffres', () {
      final result = validatePhoneNumber('+225055404712112', 'CI');
      expect(result, equals('Numero invalide (10 chiffres requis pour mobile CI)'));
    });

    test('Numero avec lettres - 05A4047121', () {
      final result = validatePhoneNumber('+22505A4047121', 'CI');
      // La lettre A est nettoyee -> il reste 9 chiffres -> invalide
      expect(result, equals('Numero invalide (10 chiffres requis pour mobile CI)'));
    });

    test('Numero avec caracteres speciaux - 05-54-04-71-21', () {
      final result = validatePhoneNumber('+22505-54-04-71-21', 'CI');
      // Les tirets sont nettoyes automatiquement -> OK
      expect(result, isNull);
    });

    test('Numero avec caracteres speciaux - 05.54.04.71.21', () {
      final result = validatePhoneNumber('+22505.54.04.71.21', 'CI');
      // Les points sont nettoyes automatiquement -> OK
      expect(result, isNull);
    });

    // ============================================
    // TESTS FONCTIONNELS - FORMATS OPERATEURS IVOIRIENS
    // ============================================

    test('Format Orange - 07XX XXXXXX', () {
      final result = validatePhoneNumber('+2250777777777', 'CI');
      expect(result, isNull);
    });

    test('Format MTN - 05XX XXXXXX', () {
      final result = validatePhoneNumber('+2250555555555', 'CI');
      expect(result, isNull);
    });

    test('Format Moov - 01XX XXXXXX', () {
      final result = validatePhoneNumber('+2250111111111', 'CI');
      expect(result, isNull);
    });

    test('Format Orange - 07XX XXXXXX (avec espaces)', () {
      final result = validatePhoneNumber('+22507 77 77 77 77', 'CI');
      expect(result, isNull);
    });

    // ============================================
    // TESTS FONCTIONNELS - ROBUSTESSE
    // ============================================

    test('Numero avec espaces multiples', () {
      final result = validatePhoneNumber('+225  05  54  04  71  21', 'CI');
      expect(result, isNull);
    });

    test('Numero avec tabulations', () {
      final result = validatePhoneNumber('+22505\t54\t04\t71\t21', 'CI');
      // Les tabulations sont nettoyees automatiquement -> OK
      expect(result, isNull);
    });

    test('Numero avec zero initial - 0554047121', () {
      final result = validatePhoneNumber('+2250554047121', 'CI');
      expect(result, isNull);
    });

    test('Numero avec prefixe double +225', () {
      final result = validatePhoneNumber('+225+2250554047121', 'CI');
      // Le double +225 est retire, reste 0554047121 -> OK
      expect(result, isNull);
    });
  });
}
