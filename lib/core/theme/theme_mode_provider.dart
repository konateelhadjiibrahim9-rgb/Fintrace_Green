import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme_config.dart';

/// Provider pour gérer le mode de thème (Gratuit vs Premium)
/// Permet de basculer dynamiquement entre les deux modes
class ThemeModeProvider extends ChangeNotifier {
  static const String _themeModeKey = 'theme_mode';
  
  ThemeMode _themeMode = ThemeMode.light;
  bool _isPremium = false;
  
  ThemeMode get themeMode => _themeMode;
  bool get isPremium => _isPremium;
  
  ThemeModeProvider() {
    _loadThemeMode();
  }
  
  /// Charge le mode de thème depuis les préférences
  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString(_themeModeKey);
    
    if (savedMode != null) {
      _themeMode = savedMode == 'premium' ? ThemeMode.dark : ThemeMode.light;
      _isPremium = savedMode == 'premium';
    }
    
    notifyListeners();
  }
  
  /// Bascule vers le mode Gratuit
  void setFreeMode() {
    _themeMode = ThemeMode.light;
    _isPremium = false;
    _saveThemeMode('free');
    notifyListeners();
  }
  
  /// Bascule vers le mode Premium
  void setPremiumMode() {
    _themeMode = ThemeMode.dark;
    _isPremium = true;
    _saveThemeMode('premium');
    notifyListeners();
  }
  
  /// Bascule le mode actuel
  void toggleThemeMode() {
    if (_isPremium) {
      setFreeMode();
    } else {
      setPremiumMode();
    }
  }
  
  /// Sauvegarde le mode de thème dans les préférences
  Future<void> _saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
  }
  
  /// Retourne le thème approprié selon le mode actuel
  ThemeData getTheme() {
    return _isPremium ? ThemeConfig.premiumTheme : ThemeConfig.freeTheme;
  }
  
  /// Retourne le thème approprié selon le mode spécifié
  static ThemeData getThemeByMode(ThemeMode mode) {
    return mode == ThemeMode.dark 
        ? ThemeConfig.premiumTheme 
        : ThemeConfig.freeTheme;
  }
}

/// Widget pour envelopper l'application avec le ThemeModeProvider
class ThemeModeProviderWidget extends StatefulWidget {
  final Widget child;
  
  const ThemeModeProviderWidget({
    required this.child,
    super.key,
  });
  
  @override
  State<ThemeModeProviderWidget> createState() => _ThemeModeProviderWidgetState();
}

class _ThemeModeProviderWidgetState extends State<ThemeModeProviderWidget> {
  late ThemeModeProvider _themeModeProvider;
  
  @override
  void initState() {
    super.initState();
    _themeModeProvider = ThemeModeProvider();
  }
  
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _themeModeProvider,
      child: widget.child,
    );
  }
}

/// Widget pour accéder au ThemeModeProvider
class ThemeModeBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, ThemeModeProvider provider) builder;
  
  const ThemeModeBuilder({
    required this.builder,
    super.key,
  });
  
  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeModeProvider>(
      builder: (context, provider, child) {
        return builder(context, provider);
      },
    );
  }
}
