enum MobileMoneyProvider {
  orangeMoney('Orange Money', 'orange', '#FF7900'),
  moovMoney('Moov Money', 'moov', '#009FE3'),
  mtnMoney('MTN Mobile Money', 'mtn', '#FFCC00'),
  wave('Wave', 'wave', '#00D9A5'),
  airtelMoney('Airtel Money', 'airtel', '#ED1C24');

  final String displayName;
  final String code;
  final String brandColor;

  const MobileMoneyProvider(this.displayName, this.code, this.brandColor);

  static MobileMoneyProvider? fromCode(String code) {
    try {
      return MobileMoneyProvider.values.firstWhere((p) => p.code == code);
    } catch (e) {
      return null;
    }
  }

  /// Retourne le nom du provider au format attendu par le backend
  String get backendName {
    switch (this) {
      case MobileMoneyProvider.orangeMoney:
        return 'orangeMoney';
      case MobileMoneyProvider.moovMoney:
        return 'moovMoney';
      case MobileMoneyProvider.mtnMoney:
        return 'mtnMobileMoney';
      case MobileMoneyProvider.wave:
        return 'wave';
      case MobileMoneyProvider.airtelMoney:
        return 'airtelMoney';
    }
  }
}
