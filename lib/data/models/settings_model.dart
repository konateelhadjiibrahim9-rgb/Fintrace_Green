enum ThemeMode { light, dark, system }

enum CurrencyDisplay { symbol, code, both }

enum DateFormat { ddMMyyyy, mmDdyyyy, yyyyMmDd }

class SettingsModel {
  final String userId;
  final ThemeMode themeMode;
  final String languageCode;
  final CurrencyDisplay currencyDisplay;
  final DateFormat dateFormat;
  final bool enableBiometric;
  final bool enableNotifications;
  final bool enableDataBackup;
  final DateTime? lastBackupDate;
  final bool autoBackup;
  final int autoBackupFrequencyDays;
  final bool enableOfflineMode;
  final int maxOfflineTransactions;
  final bool shareAnonymousAnalytics;

  SettingsModel({
    required this.userId,
    this.themeMode = ThemeMode.system,
    this.languageCode = 'fr',
    this.currencyDisplay = CurrencyDisplay.symbol,
    this.dateFormat = DateFormat.ddMMyyyy,
    this.enableBiometric = false,
    this.enableNotifications = true,
    this.enableDataBackup = true,
    this.lastBackupDate,
    this.autoBackup = true,
    this.autoBackupFrequencyDays = 7,
    this.enableOfflineMode = true,
    this.maxOfflineTransactions = 100,
    this.shareAnonymousAnalytics = false,
  });

  String getThemeModeLabel() {
    switch (themeMode) {
      case ThemeMode.light:
        return 'Clair';
      case ThemeMode.dark:
        return 'Sombre';
      case ThemeMode.system:
        return 'Système';
    }
  }

  String getDateFormatLabel() {
    switch (dateFormat) {
      case DateFormat.ddMMyyyy:
        return 'dd/MM/yyyy';
      case DateFormat.mmDdyyyy:
        return 'mm/dd/yyyy';
      case DateFormat.yyyyMmDd:
        return 'yyyy/mm/dd';
    }
  }

  String getCurrencyDisplayLabel() {
    switch (currencyDisplay) {
      case CurrencyDisplay.symbol:
        return 'Symbole (XOF)';
      case CurrencyDisplay.code:
        return 'Code (XOF)';
      case CurrencyDisplay.both:
        return 'Les deux';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'themeMode': themeMode.name,
      'languageCode': languageCode,
      'currencyDisplay': currencyDisplay.name,
      'dateFormat': dateFormat.name,
      'enableBiometric': enableBiometric,
      'enableNotifications': enableNotifications,
      'enableDataBackup': enableDataBackup,
      'lastBackupDate': lastBackupDate?.toIso8601String(),
      'autoBackup': autoBackup,
      'autoBackupFrequencyDays': autoBackupFrequencyDays,
      'enableOfflineMode': enableOfflineMode,
      'maxOfflineTransactions': maxOfflineTransactions,
      'shareAnonymousAnalytics': shareAnonymousAnalytics,
    };
  }

  static SettingsModel fromJson(Map<String, dynamic> json) {
    return SettingsModel(
      userId: json['userId'] ?? '',
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      languageCode: json['languageCode'] ?? 'fr',
      currencyDisplay: CurrencyDisplay.values.firstWhere(
        (e) => e.name == json['currencyDisplay'],
        orElse: () => CurrencyDisplay.symbol,
      ),
      dateFormat: DateFormat.values.firstWhere(
        (e) => e.name == json['dateFormat'],
        orElse: () => DateFormat.ddMMyyyy,
      ),
      enableBiometric: json['enableBiometric'] ?? false,
      enableNotifications: json['enableNotifications'] ?? true,
      enableDataBackup: json['enableDataBackup'] ?? true,
      lastBackupDate: json['lastBackupDate'] != null
          ? DateTime.parse(json['lastBackupDate'])
          : null,
      autoBackup: json['autoBackup'] ?? true,
      autoBackupFrequencyDays: json['autoBackupFrequencyDays'] ?? 7,
      enableOfflineMode: json['enableOfflineMode'] ?? true,
      maxOfflineTransactions: json['maxOfflineTransactions'] ?? 100,
      shareAnonymousAnalytics: json['shareAnonymousAnalytics'] ?? false,
    );
  }

  SettingsModel copyWith({
    String? userId,
    ThemeMode? themeMode,
    String? languageCode,
    CurrencyDisplay? currencyDisplay,
    DateFormat? dateFormat,
    bool? enableBiometric,
    bool? enableNotifications,
    bool? enableDataBackup,
    DateTime? lastBackupDate,
    bool? autoBackup,
    int? autoBackupFrequencyDays,
    bool? enableOfflineMode,
    int? maxOfflineTransactions,
    bool? shareAnonymousAnalytics,
  }) {
    return SettingsModel(
      userId: userId ?? this.userId,
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      currencyDisplay: currencyDisplay ?? this.currencyDisplay,
      dateFormat: dateFormat ?? this.dateFormat,
      enableBiometric: enableBiometric ?? this.enableBiometric,
      enableNotifications: enableNotifications ?? this.enableNotifications,
      enableDataBackup: enableDataBackup ?? this.enableDataBackup,
      lastBackupDate: lastBackupDate ?? this.lastBackupDate,
      autoBackup: autoBackup ?? this.autoBackup,
      autoBackupFrequencyDays:
          autoBackupFrequencyDays ?? this.autoBackupFrequencyDays,
      enableOfflineMode: enableOfflineMode ?? this.enableOfflineMode,
      maxOfflineTransactions:
          maxOfflineTransactions ?? this.maxOfflineTransactions,
      shareAnonymousAnalytics:
          shareAnonymousAnalytics ?? this.shareAnonymousAnalytics,
    );
  }
}
