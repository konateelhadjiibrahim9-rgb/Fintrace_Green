/// Configuration de l'émulateur Flutter pour tests
/// Simule des appareils populaires en Côte d'Ivoire
class EmulatorConfig {
  // Appareils populaires en Côte d'Ivoire
  static const Map<String, DeviceConfig> popularDevices = {
    'samsung_a54': DeviceConfig(
      name: 'Samsung Galaxy A54',
      platform: 'android',
      model: 'SM-A546B',
      resolution: '1080x2400',
      density: 3.0,
      apiLevel: 33,
    ),
    'iphone_13': DeviceConfig(
      name: 'iPhone 13',
      platform: 'ios',
      model: 'iPhone14,5',
      resolution: '1170x2532',
      density: 3.0,
      apiLevel: 16,
    ),
    'tecno_spark': DeviceConfig(
      name: 'Tecno Spark 10 Pro',
      platform: 'android',
      model: 'TECNO-KI5q',
      resolution: '1080x2460',
      density: 2.5,
      apiLevel: 31,
    ),
    'infinix_note': DeviceConfig(
      name: 'Infinix Note 12 VIP',
      platform: 'android',
      model: 'Infinix-X6711B',
      resolution: '1080x2400',
      density: 2.75,
      apiLevel: 32,
    ),
  };

  // Configuration par défaut pour tests
  static const DeviceConfig defaultDevice = popularDevices['samsung_a54']!;
}

class DeviceConfig {
  final String name;
  final String platform;
  final String model;
  final String resolution;
  final double density;
  final int apiLevel;

  const DeviceConfig({
    required this.name,
    required this.platform,
    required this.model,
    required this.resolution,
    required this.density,
    required this.apiLevel,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'platform': platform,
      'model': model,
      'resolution': resolution,
      'density': density,
      'apiLevel': apiLevel,
    };
  }
}

/// Commandes pour lancer l'émulateur headless
class EmulatorCommands {
  static String launchDevice(String deviceId) {
    return 'flutter emulators --launch $deviceId';
  }

  static String createDevice(DeviceConfig config) {
    return 'flutter emulators create --name ${config.name} --device ${config.platform}';
  }

  static String listDevices() {
    return 'flutter emulators';
  }

  static String runHeadless(String deviceId) {
    return 'flutter drive --device-id=$deviceId';
  }
}
