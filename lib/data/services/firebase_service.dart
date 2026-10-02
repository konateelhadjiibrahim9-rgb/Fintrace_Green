import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../core/config/firebase_environment.dart';
import '../../core/utils/app_logger.dart';
import 'api_client.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();

  late FirebaseAuth _auth;
  late FirebaseFirestore _firestore;
  late FirebaseStorage _storage;

  factory FirebaseService() {
    return _instance;
  }

  FirebaseService._internal() {
    _auth = FirebaseAuth.instance;
    _firestore = FirebaseFirestore.instance;
    _storage = FirebaseStorage.instance;
  }

  // Getters
  FirebaseAuth get auth => _auth;
  FirebaseFirestore get firestore => _firestore;
  FirebaseStorage get storage => _storage;
  User? get currentUser => _auth.currentUser;

  // Initialize Firebase
  Future<void> initialize() async {
    try {
      await FirebaseEnvironment.initialize();

      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _storage = FirebaseStorage.instance;

      // Configuration Firestore
      _firestore.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      AppLogger.info('✅ Firebase initialized successfully');
    } catch (e) {
      AppLogger.error('❌ Firebase initialization error', e);
      rethrow;
    }
  }

  // Auth Methods
  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      AppLogger.info('✅ User signed up: ${credential.user?.email}');
      return credential;
    } on FirebaseAuthException catch (e) {
      AppLogger.error('❌ Signup error: ${e.message}', e);
      rethrow;
    }
  }

  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      AppLogger.info('✅ User logged in: ${credential.user?.email}');
      return credential;
    } on FirebaseAuthException catch (e) {
      AppLogger.error('❌ Login error: ${e.message}', e);
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      AppLogger.info('✅ User logged out');
    } catch (e) {
      AppLogger.error('❌ Logout error', e);
      rethrow;
    }
  }

  Future<void> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      AppLogger.info('✅ Password reset email sent to $email');
    } on FirebaseAuthException catch (e) {
      AppLogger.error('❌ Password reset error: ${e.message}', e);
      rethrow;
    }
  }

  // Firestore Methods
  Future<void> createUser({
    required String uid,
    required String email,
    required String fullName,
    String? profileImage,
    String? phoneNumber,
    String? displayName,
    String? photoUrl,
    String? currency,
    String? language,
    bool? notificationsEnabled,
  }) async {
    try {
      final payload = <String, dynamic>{
        'email': email,
        'fullName': fullName,
        if (profileImage != null) 'profileImage': profileImage,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
        if (displayName != null) 'displayName': displayName,
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (currency != null) 'currency': currency,
        if (language != null) 'language': language,
        if (notificationsEnabled != null)
          'notificationsEnabled': notificationsEnabled,
      };

      payload['createdAt'] = FieldValue.serverTimestamp();
      payload['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore.collection('users').doc(uid).set(payload);
      AppLogger.info('✅ User document created: $uid');
    } catch (e) {
      AppLogger.error('❌ Error creating user document', e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUser({required String uid}) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      return doc.data();
    } catch (e) {
      AppLogger.error('❌ Error getting user', e);
      rethrow;
    }
  }

  Future<void> updateUser({
    required String uid,
    String? fullName,
    String? displayName,
    String? profileImage,
    String? profilePhoto,
    String? phoneNumber,
    String? photoUrl,
    String? currency,
    String? language,
    bool? notificationsEnabled,
    String? fcmToken,
    bool removeFcmToken = false,
  }) async {
    try {
      final data = <String, dynamic>{
        if (fullName != null) 'fullName': fullName,
        if (displayName != null) 'displayName': displayName,
        if (profileImage != null) 'profileImage': profileImage,
        if (profilePhoto != null) 'profilePhoto': profilePhoto,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (currency != null) 'currency': currency,
        if (language != null) 'language': language,
        if (notificationsEnabled != null)
          'notificationsEnabled': notificationsEnabled,
        if (fcmToken != null) 'fcmToken': fcmToken,
        if (removeFcmToken) 'fcmToken': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (data.length == 1) return;

      await _firestore.collection('users').doc(uid).update(data);
      AppLogger.info('✅ User updated: $uid');
    } catch (e) {
      AppLogger.error('❌ Error updating user', e);
      rethrow;
    }
  }

  // Legacy compatibility entry point. Mutations are routed through the
  // authenticated backend so quota, ledger and idempotency cannot be bypassed.
  Future<void> addTransaction({
    required String userId,
    required Map<String, dynamic> transactionData,
  }) async {
    try {
      final idempotencyKey = transactionData['idempotencyKey']?.toString();
      if (idempotencyKey == null || idempotencyKey.isEmpty) {
        throw ArgumentError('idempotencyKey est requis pour une transaction.');
      }
      await ApiClient().post(
        '/transactions',
        data: {
          ...transactionData,
          'idempotencyKey': idempotencyKey,
        },
        options: await ApiClient().authenticatedOptions(),
      );
      AppLogger.info('✅ Transaction routed through backend for user: $userId');
    } catch (e) {
      AppLogger.error('❌ Error adding transaction', e);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getTransactions({
    required String userId,
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      AppLogger.error('❌ Error getting transactions', e);
      rethrow;
    }
  }

  // Storage Methods
  Future<String> uploadProfileImage({
    required String userId,
    required String filePath,
  }) async {
    try {
      final file = await _storage
          .ref()
          .child('profiles/$userId/profile.jpg')
          .putFile(filePath as dynamic);

      final url = await file.ref.getDownloadURL();
      AppLogger.info('✅ Profile image uploaded: $url');
      return url;
    } catch (e) {
      AppLogger.error('❌ Error uploading profile image', e);
      rethrow;
    }
  }

  Future<void> deleteProfileImage({required String userId}) async {
    try {
      await _storage.ref().child('profiles/$userId/profile.jpg').delete();
      AppLogger.info('✅ Profile image deleted');
    } catch (e) {
      AppLogger.error('❌ Error deleting profile image', e);
      rethrow;
    }
  }

  // Check Auth State
  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  User? getCurrentUser() {
    return _auth.currentUser;
  }

  bool isLoggedIn() {
    return _auth.currentUser != null;
  }
}
