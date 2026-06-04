import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/core/services/localization_service.dart';
import 'package:fin_trace/presentation/providers/user_preferences_provider.dart';

/// Extension pour faciliter l'accès aux traductions dans les widgets
extension LocalizationExtension on BuildContext {
  String tr(String key) {
    // Récupérer la langue depuis le provider
    final container = ProviderScope.containerOf(this);
    final language = container.read(languageProvider);
    return LocalizationService.translate(key, language);
  }
}

/// Helper pour les widgets Consumer
class AppLocalizations {
  final String language;

  AppLocalizations(this.language);

  String translate(String key) {
    return LocalizationService.translate(key, language);
  }

  String get home => translate('home');
  String get transactions => translate('transactions');
  String get budget => translate('budget');
  String get aiAnalytics => translate('ai_analytics');
  String get profile => translate('profile');

  String get welcome => translate('welcome');
  String get balance => translate('balance');
  String get income => translate('income');
  String get expenses => translate('expenses');
  String get recentTransactions => translate('recent_transactions');
  String get budgetOverview => translate('budget_overview');
  String get viewAll => translate('view_all');

  String get addTransaction => translate('add_transaction');
  String get allTransactions => translate('all_transactions');
  String get filter => translate('filter');
  String get search => translate('search');
  String get amount => translate('amount');
  String get category => translate('category');
  String get date => translate('date');
  String get description => translate('description');
  String get type => translate('type');

  String get addBudget => translate('add_budget');
  String get budgetLimit => translate('budget_limit');
  String get spent => translate('spent');
  String get remaining => translate('remaining');
  String get budgetExceeded => translate('budget_exceeded');
  String get onTrack => translate('on_track');

  String get myProfile => translate('my_profile');
  String get financialManagement => translate('financial_management');
  String get myAccounts => translate('my_accounts');
  String get savingsGoals => translate('savings_goals');
  String get invoices => translate('invoices');
  String get mobileMoney => translate('mobile_money');
  String get subscriptionOffers => translate('subscription_offers');
  String get premium => translate('premium');
  String get partnerOffers => translate('partner_offers');
  String get paymentMethods => translate('payment_methods');
  String get settings => translate('settings');
  String get notifications => translate('notifications');
  String get languageSetting => translate('language');
  String get currencySetting => translate('currency');
  String get security => translate('security');
  String get account => translate('account');
  String get logout => translate('logout');
  String get deleteAccount => translate('delete_account');

  String get insights => translate('insights');
  String get predictions => translate('predictions');
  String get trends => translate('trends');
  String get recommendations => translate('recommendations');
  String get aiAnalysis => translate('ai_analysis');
  String get spendingPatterns => translate('spending_patterns');
  String get financialForecast => translate('financial_forecast');

  String get upgradeToPremium => translate('upgrade_to_premium');
  String get monthly => translate('monthly');
  String get yearly => translate('yearly');
  String get subscribe => translate('subscribe');
  String get currentPlan => translate('current_plan');
  String get features => translate('features');

  String get partners => translate('partners');
  String get searchPartner => translate('search_partner');
  String get all => translate('all');
  String get restaurants => translate('restaurants');
  String get shopping => translate('shopping');
  String get viewOffer => translate('view_offer');
  String get redeem => translate('redeem');

  String get addPaymentMethod => translate('add_payment_method');
  String get cardNumber => translate('card_number');
  String get expiryDate => translate('expiry_date');
  String get cvv => translate('cvv');
  String get defaultMethod => translate('default');

  String get save => translate('save');
  String get cancel => translate('cancel');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get confirm => translate('confirm');
  String get close => translate('close');
  String get loading => translate('loading');
  String get error => translate('error');
  String get success => translate('success');
  String get warning => translate('warning');
  String get info => translate('info');
  String get yes => translate('yes');
  String get no => translate('no');
  String get ok => translate('ok');

  String get food => translate('food');
  String get transport => translate('transport');
  String get entertainment => translate('entertainment');
  String get shoppingCat => translate('shopping_cat');
  String get health => translate('health');
  String get services => translate('services');
  String get other => translate('other');

  String get noData => translate('no_data');
  String get noTransactions => translate('no_transactions');
  String get noBudgets => translate('no_budgets');
  String get transactionAdded => translate('transaction_added');
  String get budgetAdded => translate('budget_added');
  String get changesSaved => translate('changes_saved');
  String get areYouSure => translate('are_you_sure');
  String get cannotUndo => translate('cannot_undo');
}

/// Provider pour AppLocalizations
final appLocalizationsProvider = Provider<AppLocalizations>((ref) {
  final language = ref.watch(languageProvider);
  return AppLocalizations(language);
});
