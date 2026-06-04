import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._internal();
  late final SharedPreferences _prefs;

  factory LocalStorageService() {
    return _instance;
  }

  LocalStorageService._internal();

  // Initialiser
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Clés de stockage
  static const String _userTokenKey = 'user_token';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userNameKey = 'user_name';

  // Token
  Future<void> saveToken(String token) async {
    await _prefs.setString(_userTokenKey, token);
  }

  String? getToken() {
    return _prefs.getString(_userTokenKey);
  }

  Future<void> removeToken() async {
    await _prefs.remove(_userTokenKey);
  }

  bool hasToken() {
    return _prefs.containsKey(_userTokenKey);
  }

  // User ID
  Future<void> saveUserId(String userId) async {
    await _prefs.setString(_userIdKey, userId);
  }

  String? getUserId() {
    return _prefs.getString(_userIdKey);
  }

  Future<void> removeUserId() async {
    await _prefs.remove(_userIdKey);
  }

  // User Email
  Future<void> saveUserEmail(String email) async {
    await _prefs.setString(_userEmailKey, email);
  }

  String? getUserEmail() {
    return _prefs.getString(_userEmailKey);
  }

  // User Name
  Future<void> saveUserName(String name) async {
    await _prefs.setString(_userNameKey, name);
  }

  String? getUserName() {
    return _prefs.getString(_userNameKey);
  }

  // Clear all
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}
