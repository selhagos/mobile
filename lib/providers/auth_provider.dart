import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _user;
  String? _userRole;
  Map<String, dynamic>? _userData;
  bool _isLoading = false;

  User? get user => _user;
  String? get userRole => _userRole;
  Map<String, dynamic>? get userData => _userData;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) async {
      _user = user;
      if (user != null) {
        await _loadUserData();
      } else {
        _userRole = null;
        _userData = null;
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserData() async {
    if (_user != null) {
      try {
        final doc = await _firestore.collection('users').doc(_user!.uid).get();
        if (doc.exists) {
          // FIX: Safe type casting to avoid List<Object?> error
          final data = doc.data();
          if (data != null && data is Map<String, dynamic>) {
            _userData = data;
            _userRole = _userData?['role']?.toString();
            print('✅ User data loaded: $_userRole');
          } else {
            print('⚠️ Invalid user data format');
            _userRole = null;
            _userData = null;
          }
        } else {
          print('⚠️ User document not found for UID: ${_user!.uid}');
          _userRole = null;
          _userData = null;

          // Auto-create basic user document if it doesn't exist
          await _createBasicUserDocument();
        }
      } catch (e) {
        print('❌ Error loading user data: $e');
        _userRole = null;
        _userData = null;
      }
      notifyListeners();
    }
  }

  Future<void> _createBasicUserDocument() async {
    if (_user != null) {
      try {
        await _firestore.collection('users').doc(_user!.uid).set({
          'uid': _user!.uid,
          'email': _user!.email,
          'role': 'user', // Default role
          'fullName':
              _user!.displayName ?? _user!.email?.split('@').first ?? 'User',
          'createdAt': FieldValue.serverTimestamp(),
          'isActive': true,
        });
        print('✅ Auto-created basic user document for: ${_user!.email}');
        await _loadUserData(); // Reload user data
      } catch (e) {
        print('❌ Error creating basic user document: $e');
      }
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // ==================== ADMIN SETUP METHOD ====================

  Future<void> createAdminUserIfNotExists() async {
    try {
      final adminEmail = 'admin@mamhas.com';
      final adminPassword = 'Admin123!';

      print('🔧 Checking admin user setup...');

      // Check if admin user already exists in Auth
      try {
        // Try to sign in to check if user exists
        final result = await _auth.signInWithEmailAndPassword(
          email: adminEmail,
          password: adminPassword,
        );

        if (result.user != null) {
          print('✅ Admin user already exists in Auth: ${result.user!.uid}');

          // Check if user document exists in Firestore
          final userDoc =
              await _firestore.collection('users').doc(result.user!.uid).get();
          if (!userDoc.exists) {
            print('⚠️ Admin user document not found in Firestore, creating...');
            await _firestore.collection('users').doc(result.user!.uid).set({
              'uid': result.user!.uid,
              'email': adminEmail,
              'role': 'admin',
              'fullName': 'System Administrator',
              'createdAt': FieldValue.serverTimestamp(),
              'isActive': true,
            });
            print('✅ Admin user document created in Firestore');
          } else {
            print('✅ Admin user document already exists in Firestore');
          }

          // Sign out after setup
          await _auth.signOut();
        }
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          print('🔧 Creating new admin user...');
          // Create admin user in Firebase Auth
          final userCredential = await _auth.createUserWithEmailAndPassword(
            email: adminEmail,
            password: adminPassword,
          );

          final user = userCredential.user;
          if (user != null) {
            // Create admin user document in Firestore
            await _firestore.collection('users').doc(user.uid).set({
              'uid': user.uid,
              'email': adminEmail,
              'role': 'admin',
              'fullName': 'System Administrator',
              'createdAt': FieldValue.serverTimestamp(),
              'isActive': true,
            });

            print('✅ Admin user created successfully');
            print('🔑 Email: $adminEmail');
            print('🔑 Password: $adminPassword');
            print('🔑 UID: ${user.uid}');
          }
        } else {
          print('❌ Error checking admin user: ${e.code} - ${e.message}');
        }
      }
    } catch (e) {
      print('❌ Error in admin setup: $e');
    }
  }

  // ==================== AUTHENTICATION METHODS ====================

  // Generic login method for all user types
  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      print('🔐 Starting login for: $email');

      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      _user = userCredential.user;
      print('✅ Firebase auth successful: ${_user!.uid}');

      // Load user data with error handling
      await _loadUserData();

      if (_userRole == null) {
        throw Exception(
            'User profile not found. Please contact administrator.');
      }

      print('✅ Login completed. Role: $_userRole');
    } on FirebaseAuthException catch (e) {
      print('❌ Firebase Auth Error: ${e.code} - ${e.message}');
      throw _getAuthErrorMessage(e);
    } catch (e) {
      print('❌ Unexpected login error: $e');
      // Handle the specific type casting error
      if (e.toString().contains('List<Object?>') ||
          e.toString().contains('PigeonUserDetails')) {
        throw Exception('System configuration error. Please restart the app.');
      }
      throw Exception(
          'Login failed. Please check your credentials and try again.');
    } finally {
      _setLoading(false);
    }
  }

  // Role-specific login methods
  Future<void> adminLogin(String email, String password) async {
    await login(email, password);
    if (_userRole != 'admin') {
      await logout();
      throw Exception('Access denied: Administrator privileges required.');
    }
  }

  Future<void> motherLogin(String email, String password) async {
    await login(email, password);
    if (_userRole != 'mother') {
      await logout();
      throw Exception('User is not registered as mother.');
    }
  }

  Future<void> staffLogin(String email, String password) async {
    await login(email, password);
    if (_userRole != 'physician' && _userRole != 'fpworker') {
      await logout();
      throw Exception('Invalid user role for staff login.');
    }
  }

  // Helper method for auth error messages
  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Invalid email address format.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many login attempts. Please try again later.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return 'Login failed: ${e.message ?? e.code}';
    }
  }

  // ==================== REGISTRATION METHODS ====================

  Future<void> registerMother({
    required String email,
    required String password,
    required String fullName,
    required int age,
    required int pregnancyWeek,
    required String address,
    required String phone,
  }) async {
    _setLoading(true);
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userId = userCredential.user!.uid;
      final now = FieldValue.serverTimestamp();

      // Create user document
      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'email': email.trim(),
        'role': 'mother',
        'fullName': fullName,
        'phone': phone,
        'createdAt': now,
        'isActive': true,
      });

      // Create mother profile document
      await _firestore.collection('mothers').doc(userId).set({
        'userId': userId,
        'fullName': fullName,
        'age': age,
        'pregnancyWeek': pregnancyWeek,
        'address': address,
        'phone': phone,
        'assignedPhysician': null,
        'assignedFPWorker': null,
        'createdAt': now,
        'lastUpdated': now,
      });

      _user = userCredential.user;
      await _loadUserData();
      print('✅ Mother registered successfully: $email');
    } on FirebaseAuthException catch (e) {
      throw _getAuthErrorMessage(e);
    } catch (e) {
      throw Exception('Registration failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> registerPhysician({
    required String email,
    required String password,
    required String fullName,
    required String specialization,
    required String region,
    String? phone,
  }) async {
    _setLoading(true);
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userId = userCredential.user!.uid;
      final now = FieldValue.serverTimestamp();

      // Create user document
      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'email': email.trim(),
        'role': 'physician',
        'fullName': fullName,
        'phone': phone,
        'createdAt': now,
        'isActive': true,
      });

      // Create physician profile document
      await _firestore.collection('physicians').doc(userId).set({
        'userId': userId,
        'fullName': fullName,
        'specialization': specialization,
        'region': region,
        'phone': phone,
        'assignedMothers': [],
        'createdAt': now,
        'lastUpdated': now,
      });

      _user = userCredential.user;
      await _loadUserData();
      print('✅ Physician registered successfully: $email');
    } on FirebaseAuthException catch (e) {
      throw _getAuthErrorMessage(e);
    } catch (e) {
      throw Exception('Registration failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> registerFPWorker({
    required String email,
    required String password,
    required String fullName,
    required String area,
    String? phone,
  }) async {
    _setLoading(true);
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userId = userCredential.user!.uid;
      final now = FieldValue.serverTimestamp();

      // Create user document
      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'email': email.trim(),
        'role': 'fpworker',
        'fullName': fullName,
        'phone': phone,
        'createdAt': now,
        'isActive': true,
      });

      // Create FP worker profile document
      await _firestore.collection('fpworkers').doc(userId).set({
        'userId': userId,
        'fullName': fullName,
        'area': area,
        'phone': phone,
        'assignedMothers': [],
        'createdAt': now,
        'lastUpdated': now,
      });

      _user = userCredential.user;
      await _loadUserData();
      print('✅ FP Worker registered successfully: $email');
    } on FirebaseAuthException catch (e) {
      throw _getAuthErrorMessage(e);
    } catch (e) {
      throw Exception('Registration failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  // ==================== ADMIN USER MANAGEMENT ====================

  Future<void> createStaffUser({
    required String email,
    required String password,
    required String fullName,
    required String role, // 'physician' or 'fpworker'
    required String specialization,
    required String region,
    String? phone,
  }) async {
    _setLoading(true);
    try {
      final adminUser = _auth.currentUser;
      if (adminUser == null) throw Exception('Admin not logged in');

      // Verify admin role
      final adminDoc =
          await _firestore.collection('users').doc(adminUser.uid).get();
      if (!adminDoc.exists || adminDoc.data()!['role'] != 'admin') {
        throw Exception('Only admin can create staff users');
      }

      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userId = userCredential.user!.uid;
      final now = FieldValue.serverTimestamp();

      // Create user document
      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'email': email.trim(),
        'role': role,
        'fullName': fullName,
        'phone': phone,
        'createdBy': adminUser.uid,
        'createdAt': now,
        'isActive': true,
      });

      // Create role-specific document
      if (role == 'physician') {
        await _firestore.collection('physicians').doc(userId).set({
          'userId': userId,
          'fullName': fullName,
          'specialization': specialization,
          'region': region,
          'phone': phone,
          'assignedMothers': [],
          'createdBy': adminUser.uid,
          'createdAt': now,
          'lastUpdated': now,
        });
      } else if (role == 'fpworker') {
        await _firestore.collection('fpworkers').doc(userId).set({
          'userId': userId,
          'fullName': fullName,
          'area': region,
          'phone': phone,
          'assignedMothers': [],
          'createdBy': adminUser.uid,
          'createdAt': now,
          'lastUpdated': now,
        });
      }

      print('✅ Staff user created successfully: $email ($role)');
    } on FirebaseAuthException catch (e) {
      throw _getAuthErrorMessage(e);
    } catch (e) {
      throw Exception('User creation failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  // ==================== UTILITY METHODS ====================

  Future<void> resetPassword(String email) async {
    _setLoading(true);
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _getAuthErrorMessage(e);
    } catch (e) {
      throw Exception('Password reset failed: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _auth.signOut();
      _user = null;
      _userRole = null;
      _userData = null;
      print('✅ Logout successful');
    } catch (e) {
      print('❌ Logout error: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Clear local data without signing out
  void clearLocalData() {
    _user = null;
    _userRole = null;
    _userData = null;
    notifyListeners();
  }

  // Check if user has specific role
  bool hasRole(String role) {
    return _userRole == role;
  }

  // Check if user is admin
  bool get isAdmin => _userRole == 'admin';

  // Check if user is mother
  bool get isMother => _userRole == 'mother';

  // Check if user is physician
  bool get isPhysician => _userRole == 'physician';

  // Check if user is fpworker
  bool get isFPWorker => _userRole == 'fpworker';

  // Get user display name
  String get displayName {
    if (_userData != null && _userData!['fullName'] != null) {
      return _userData!['fullName']!;
    }
    return _user?.displayName ?? _user?.email?.split('@').first ?? 'User';
  }

  // Check if user profile is complete
  bool get isProfileComplete {
    return _userData != null &&
        _userData!['fullName'] != null &&
        _userData!['fullName']!.isNotEmpty;
  }
}
