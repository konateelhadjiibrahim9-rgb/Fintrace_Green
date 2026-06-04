import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'firebase_options.dart';
import '../../core/utils/app_logger.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();

  late final FirebaseAuth _auth;
  late final FirebaseFirestore _firestore;
  late final FirebaseStorage _storage;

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
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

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
    required Map<String, dynamic> userData,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        ...userData,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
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
    required Map<String, dynamic> data,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppLogger.info('✅ User updated: $uid');
    } catch (e) {
      AppLogger.error('❌ Error updating user', e);
      rethrow;
    }
  }

  // Transactions Collection
  Future<void> addTransaction({
    required String userId,
    required Map<String, dynamic> transactionData,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .add({...transactionData, 'createdAt': FieldValue.serverTimestamp()});
      AppLogger.info('✅ Transaction added for user: $userId');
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
          .collection('users')
          .doc(userId)
          .collection('transactions')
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
