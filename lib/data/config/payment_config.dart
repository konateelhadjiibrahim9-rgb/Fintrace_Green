/// Configuration des méthodes de paiement pour les abonnements Premium Fintrace Green
/// Ce fichier centralise toutes les options de paiement disponibles et leurs paramètres
library;

import 'package:flutter/material.dart';
import '../models/payment_method_model.dart';

/// Configuration des couleurs par provider Mobile Money
class MobileMoneyColors {
  static const Map<MobileMoneyProvider, Color> providerColors = {
    MobileMoneyProvider.orangeMoney: Color(0xFFFF6600),
    MobileMoneyProvider.moovMoney: Color(0xFF00B4D8),
    MobileMoneyProvider.mtnMoney: Color(0xFFFF6B35),
    MobileMoneyProvider.wave: Color(0xFF00D9FF),
    MobileMoneyProvider.freeMoney: Color(0xFF1428A0),
  };

  static const Map<MobileMoneyProvider, Color> providerDarkColors = {
    MobileMoneyProvider.orangeMoney: Color(0xFFE85D00),
    MobileMoneyProvider.moovMoney: Color(0xFF0096C7),
    MobileMoneyProvider.mtnMoney: Color(0xFFE85A2B),
    MobileMoneyProvider.wave: Color(0xFF00B8D4),
    MobileMoneyProvider.freeMoney: Color(0xFF0F1F8F),
  };
}

/// Configuration des providers Mobile Money
class MobileMoneyConfig {
  static const Map<MobileMoneyProvider, MobileMoneyProviderInfo> providers = {
    MobileMoneyProvider.orangeMoney: MobileMoneyProviderInfo(
      name: 'Orange Money',
      displayName: 'Orange Money',
      shortCode: 'OM',
      countryCode: '+221',
      supportPhone: '555000000',
      maxAmount: 1000000.0,
      minAmount: 100.0,
      fees: 0.0,
      processingTime: 'Instantané',
      availableCountries: [
        'SN',
        'CI',
        'ML',
        'BF',
        'NE',
        'TG',
        'CM',
        'CG',
        'CD',
        'GA',
      ],
      description: 'Paiement rapide et sécurisé via Orange Money',
      iconPath: 'assets/icons/orange_money.png',
    ),
    MobileMoneyProvider.moovMoney: MobileMoneyProviderInfo(
      name: 'Moov Money',
      displayName: 'Moov Money',
      shortCode: 'MM',
      countryCode: '+221',
      supportPhone: '777000000',
      maxAmount: 500000.0,
      minAmount: 100.0,
      fees: 0.0,
      processingTime: 'Instantané',
      availableCountries: ['SN', 'BF', 'TG', 'CI', 'CD'],
      description: 'Paiement simple et économique avec Moov Money',
      iconPath: 'assets/icons/moov_money.png',
    ),
    MobileMoneyProvider.mtnMoney: MobileMoneyProviderInfo(
      name: 'MTN Mobile Money',
      displayName: 'MTN Money',
      shortCode: 'MTN',
      countryCode: '+221',
      supportPhone: '888000000',
      maxAmount: 750000.0,
      minAmount: 100.0,
      fees: 0.0,
      processingTime: 'Instantané',
      availableCountries: ['SN', 'CI', 'CM', 'GH', 'UG', 'RW', 'ZM'],
      description: 'Paiement fiable avec le réseau MTN',
      iconPath: 'assets/icons/mtn_money.png',
    ),
    MobileMoneyProvider.wave: MobileMoneyProviderInfo(
      name: 'Wave',
      displayName: 'Wave',
      shortCode: 'WV',
      countryCode: '+221',
      supportPhone: '900000000',
      maxAmount: 2000000.0,
      minAmount: 100.0,
      fees: 0.0,
      processingTime: 'Instantané',
      availableCountries: ['SN', 'CI', 'BF', 'UG', 'KE', 'TZ'],
      description: 'Paiement moderne sans frais avec Wave',
      iconPath: 'assets/icons/wave.png',
    ),
    MobileMoneyProvider.freeMoney: MobileMoneyProviderInfo(
      name: 'Free Money',
      displayName: 'Free Money',
      shortCode: 'FM',
      countryCode: '+221',
      supportPhone: '999000000',
      maxAmount: 600000.0,
      minAmount: 100.0,
      fees: 0.0,
      processingTime: 'Instantané',
      availableCountries: ['SN'],
      description: 'Paiement innovant avec Free Money',
      iconPath: 'assets/icons/free_money.png',
    ),
  };
}

/// Configuration des cartes bancaires supportées
class BankCardConfig {
  static const List<BankCardType> supportedCards = [
    BankCardType.visa,
    BankCardType.mastercard,
    BankCardType.unionPay,
  ];

  static const Map<BankCardType, BankCardInfo> cardTypes = {
    BankCardType.visa: BankCardInfo(
      name: 'Visa',
      displayName: 'Visa',
      brand: 'Visa',
      pattern: r'^4[0-9]{12}(?:[0-9]{3})?$',
      cvvLength: 3,
      iconPath: 'assets/icons/visa.png',
      color: Color(0xFF1A1F71),
      supportedCountries: ['*'], // Tous les pays
    ),
    BankCardType.mastercard: BankCardInfo(
      name: 'Mastercard',
      displayName: 'Mastercard',
      brand: 'Mastercard',
      pattern: r'^5[1-5][0-9]{14}$',
      cvvLength: 3,
      iconPath: 'assets/icons/mastercard.png',
      color: Color(0xFFEB001B),
      supportedCountries: ['*'],
    ),
    BankCardType.unionPay: BankCardInfo(
      name: 'UnionPay',
      displayName: 'UnionPay',
      brand: 'UnionPay',
      pattern: r'^62[0-9]{14,17}$',
      cvvLength: 3,
      iconPath: 'assets/icons/unionpay.png',
      color: Color(0xFFD71F28),
      supportedCountries: ['*'],
    ),
  };

  static const double maxAmount = 5000000.0; // 5 millions XOF
  static const double minAmount = 500.0;
  static const double fees = 0.029; // 2.9% de frais
  static const String processingTime = 'Instantané';
  static const List<String> supportedCurrencies = ['XOF', 'EUR', 'USD'];
}

/// Configuration des coordonnées bancaires pour virements
class BankTransferConfig {
  static const List<BankAccount> bankAccounts = [
    BankAccount(
      bankName: 'Ecobank Sénégal',
      accountName: 'FINTRACE GREEN SARL',
      accountNumber: '0123456789012345',
      rib: '001234567890123456789012345',
      swiftCode: 'ECOCSNDA',
      iban: 'SN76ECOC0000123456789012345',
      currency: 'XOF',
      country: 'Sénégal',
      city: 'Dakar',
      address: 'Avenue Cheikh Anta Diop, Dakar',
      phone: '+221 33 820 00 00',
      email: 'finance@fintracegreen.com',
    ),
    BankAccount(
      bankName: 'Société Générale Sénégal',
      accountName: 'FINTRACE GREEN SARL',
      accountNumber: '0234567890123456',
      rib: '002345678901234567890123456',
      swiftCode: 'SGCISNDA',
      iban: 'SN76SGCI0000234567890123456',
      currency: 'XOF',
      country: 'Sénégal',
      city: 'Dakar',
      address: 'Boulevard de la Libération, Dakar',
      phone: '+221 33 839 50 00',
      email: 'finance@fintracegreen.com',
    ),
    BankAccount(
      bankName: 'Banque Atlantique Sénégal',
      accountName: 'FINTRACE GREEN SARL',
      accountNumber: '0345678901234567',
      rib: '003456789012345678901234567',
      swiftCode: 'BASCSNDA',
      iban: 'SN76BASC0000345678901234567',
      currency: 'XOF',
      country: 'Sénégal',
      city: 'Dakar',
      address: 'Place de l\'Indépendance, Dakar',
      phone: '+221 33 842 00 00',
      email: 'finance@fintracegreen.com',
    ),
  ];

  static const double maxAmount = 10000000.0; // 10 millions XOF
  static const double minAmount = 1000.0;
  static const double fees = 0.0;
  static const String processingTime = '1-2 jours ouvrables';
  static const String referencePrefix = 'SUB-';
}

/// Configuration des points de paiement physiques
class CashPaymentConfig {
  static const List<PaymentPoint> paymentPoints = [
    // Dakar
    PaymentPoint(
      id: 'dakar-plateau',
      name: 'Agence Principale - Plateau',
      address: 'Avenue Léopold Sédar Senghor, Dakar',
      city: 'Dakar',
      region: 'Dakar',
      coordinates: {'lat': 14.6928, 'lng': -17.4467},
      phone: '+221 77 123 45 67',
      email: 'dakar@fintracegreen.com',
      openingHours: 'Lun-Ven: 8h-18h, Sam: 9h-15h',
      services: ['Paiement', 'Support', 'Retrait'],
      maxAmount: 2000000.0,
      type: PaymentPointType.agency,
    ),
    PaymentPoint(
      id: 'dakar-pikine',
      name: 'Agence Pikine',
      address: 'Route de Rufisque, Pikine',
      city: 'Pikine',
      region: 'Dakar',
      coordinates: {'lat': 14.7645, 'lng': -17.3894},
      phone: '+221 77 234 56 78',
      email: 'pikine@fintracegreen.com',
      openingHours: 'Lun-Ven: 8h-18h, Sam: 9h-15h',
      services: ['Paiement', 'Support'],
      maxAmount: 1000000.0,
      type: PaymentPointType.agency,
    ),
    PaymentPoint(
      id: 'dakar-mermoz',
      name: 'Point de vente Mermoz',
      address: 'Avenue Cheikh Anta Diop, Mermoz',
      city: 'Dakar',
      region: 'Dakar',
      coordinates: {'lat': 14.7167, 'lng': -17.4677},
      phone: '+221 77 345 67 89',
      openingHours: 'Lun-Sam: 9h-20h, Dim: 10h-16h',
      services: ['Paiement'],
      maxAmount: 500000.0,
      type: PaymentPointType.partner,
    ),

    // Thiès
    PaymentPoint(
      id: 'thies-centre',
      name: 'Agence Thiès',
      address: 'Boulevard de la République, Thiès',
      city: 'Thiès',
      region: 'Thiès',
      coordinates: {'lat': 14.7833, 'lng': -16.9233},
      phone: '+221 77 456 78 90',
      email: 'thies@fintracegreen.com',
      openingHours: 'Lun-Ven: 8h-17h, Sam: 9h-13h',
      services: ['Paiement', 'Support'],
      maxAmount: 1000000.0,
      type: PaymentPointType.agency,
    ),

    // Kaolack
    PaymentPoint(
      id: 'kaolack-centre',
      name: 'Point de vente Kaolack',
      address: 'Avenue Malick Sy, Kaolack',
      city: 'Kaolack',
      region: 'Kaolack',
      coordinates: {'lat': 14.1825, 'lng': -16.2533},
      phone: '+221 77 567 89 01',
      openingHours: 'Lun-Sam: 9h-18h',
      services: ['Paiement'],
      maxAmount: 500000.0,
      type: PaymentPointType.partner,
    ),

    // Saint-Louis
    PaymentPoint(
      id: 'saintlouis-centre',
      name: 'Agence Saint-Louis',
      address: 'Rue de la Gare, Saint-Louis',
      city: 'Saint-Louis',
      region: 'Saint-Louis',
      coordinates: {'lat': 16.0179, 'lng': -16.4929},
      phone: '+221 77 678 90 12',
      email: 'saintlouis@fintracegreen.com',
      openingHours: 'Lun-Ven: 8h-17h',
      services: ['Paiement', 'Support'],
      maxAmount: 750000.0,
      type: PaymentPointType.agency,
    ),

    // Partenaires Expresso
    PaymentPoint(
      id: 'expresso-dakar',
      name: 'Partenaire Expresso - Dakar',
      address: 'Multiple points dans Dakar',
      city: 'Dakar',
      region: 'Dakar',
      coordinates: {'lat': 14.6928, 'lng': -17.4467},
      phone: '+221 789 00 12 34',
      openingHours: 'Lun-Dim: 8h-22h',
      services: ['Paiement'],
      maxAmount: 300000.0,
      type: PaymentPointType.expresso,
    ),
    PaymentPoint(
      id: 'expresso-touba',
      name: 'Partenaire Expresso - Touba',
      address: 'Centre ville, Touba',
      city: 'Touba',
      region: 'Diourbel',
      coordinates: {'lat': 14.8500, 'lng': -15.8833},
      phone: '+221 789 00 12 35',
      openingHours: 'Lun-Dim: 8h-22h',
      services: ['Paiement'],
      maxAmount: 300000.0,
      type: PaymentPointType.expresso,
    ),
  ];

  static const double maxAmount = 2000000.0; // 2 millions XOF
  static const double minAmount = 500.0;
  static const double fees = 0.0;
  static const String processingTime = '24-48h';
  static const String referencePrefix = 'CASH-';
}

/// Configuration générale des paiements
class PaymentConfig {
  static const String defaultCurrency = 'XOF';
  static const String companyName = 'FINTRACE GREEN SARL';
  static const String supportEmail = 'support@fintracegreen.com';
  static const String supportPhone = '+221 800 00 00 00';
  static const String website = 'https://fintracegreen.com';

  // Limites générales
  static const double maxDailyAmount = 5000000.0;
  static const double maxMonthlyAmount = 20000000.0;
  static const int maxTransactionsPerDay = 10;

  // TVA et taxes
  static const double vatRate = 0.18; // 18% TVA Sénégal
  static const double taxRate = 0.0; // Pas de taxe supplémentaire

  // Délais de traitement
  static const Duration otpTimeout = Duration(minutes: 10);
  static const Duration paymentTimeout = Duration(hours: 24);
  static const Duration refundDelay = Duration(days: 7);
}

// Classes de support pour la configuration

class MobileMoneyProviderInfo {
  final String name;
  final String displayName;
  final String shortCode;
  final String countryCode;
  final String supportPhone;
  final double maxAmount;
  final double minAmount;
  final double fees;
  final String processingTime;
  final List<String> availableCountries;
  final String description;
  final String iconPath;

  const MobileMoneyProviderInfo({
    required this.name,
    required this.displayName,
    required this.shortCode,
    required this.countryCode,
    required this.supportPhone,
    required this.maxAmount,
    required this.minAmount,
    required this.fees,
    required this.processingTime,
    required this.availableCountries,
    required this.description,
    required this.iconPath,
  });
}

enum BankCardType { visa, mastercard, unionPay }

class BankCardInfo {
  final String name;
  final String displayName;
  final String brand;
  final String pattern;
  final int cvvLength;
  final String iconPath;
  final Color color;
  final List<String> supportedCountries;

  const BankCardInfo({
    required this.name,
    required this.displayName,
    required this.brand,
    required this.pattern,
    required this.cvvLength,
    required this.iconPath,
    required this.color,
    required this.supportedCountries,
  });
}

class BankAccount {
  final String bankName;
  final String accountName;
  final String accountNumber;
  final String rib;
  final String swiftCode;
  final String iban;
  final String currency;
  final String country;
  final String city;
  final String address;
  final String phone;
  final String email;

  const BankAccount({
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
    required this.rib,
    required this.swiftCode,
    required this.iban,
    required this.currency,
    required this.country,
    required this.city,
    required this.address,
    required this.phone,
    required this.email,
  });
}

enum PaymentPointType { agency, partner, expresso }

class PaymentPoint {
  final String id;
  final String name;
  final String address;
  final String city;
  final String region;
  final Map<String, double> coordinates;
  final String phone;
  final String? email;
  final String openingHours;
  final List<String> services;
  final double maxAmount;
  final PaymentPointType type;

  const PaymentPoint({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.region,
    required this.coordinates,
    required this.phone,
    this.email,
    required this.openingHours,
    required this.services,
    required this.maxAmount,
    required this.type,
  });
}
