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
}
