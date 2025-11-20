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
  String? _error;

  User? get user => _user;
  String? get userRole => _userRole;
  Map<String, dynamic>? get userData => _userData;
  String? get userId => _user?.uid;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAdmin => _userRole == 'admin';
  bool get isMother => _userRole == 'mother';
  bool get isPhysician => _userRole == 'physician';
  bool get isFPWorker => _userRole == 'fpworker';
  bool get hasError => _error != null;

  AuthProvider() {
    _initializeAuthListener();
  }

  void _initializeAuthListener() {
    try {
      _auth.authStateChanges().listen((User? user) async {
        _user = user;
        if (user != null) {
          await _loadUserData();
        } else {
          _clearUserData();
        }
        notifyListeners();
      });
    } catch (e) {
      print('❌ Error initializing auth listener: $e');
      _error = 'Failed to initialize authentication';
      notifyListeners();
    }
  }

  void _clearUserData() {
    _userRole = null;
    _userData = null;
    _error = null;
  }

  void _clearError() {
    _error = null;
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    _isLoading = false;
    notifyListeners();
  }

  // ==================== USER DATA LOADING ====================

  Future<void> _loadUserData() async {
    if (_user == null) return;

    try {
      _clearError();
      final doc = await _firestore.collection('users').doc(_user!.uid).get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null && data is Map<String, dynamic>) {
          _userData = _validateUserData(data, _user!.uid);
          _userRole = _userData?['role']?.toString();
          print('✅ User data loaded successfully: $_userRole');
        } else {
          throw FormatException(
              'Invalid user data format for UID: ${_user!.uid}');
        }
      } else {
        print('⚠️ User document not found, creating basic document...');
        await _createBasicUserDocument();
        await _loadUserData(); // Reload after creation
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
      _setError('Failed to load user profile');
      _userRole = null;
      _userData = null;
    }
    notifyListeners();
  }

  Map<String, dynamic> _validateUserData(
      Map<String, dynamic> data, String uid) {
    try {
      // Validate required fields
      if (data['uid']?.toString() != uid) {
        throw FormatException('User ID mismatch in Firestore document');
      }

      if (data['email'] == null || data['email'].toString().isEmpty) {
        throw FormatException('Email is required in user data');
      }

      if (data['role'] == null || data['role'].toString().isEmpty) {
        throw FormatException('Role is required in user data');
      }

      // Validate role
      final validRoles = ['admin', 'mother', 'physician', 'fpworker'];
      final role = data['role'].toString();
      if (!validRoles.contains(role)) {
        throw FormatException('Invalid user role: $role');
      }

      return data;
    } catch (e) {
      print('❌ User data validation failed: $e');
      rethrow;
    }
  }

  Future<void> _createBasicUserDocument() async {
    if (_user == null) return;

    try {
      final userData = {
        'uid': _user!.uid,
        'email': _user!.email ?? 'unknown@email.com',
        'role': 'user', // Default role
        'fullName':
            _user!.displayName ?? _user!.email?.split('@').first ?? 'User',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
      };

      await _firestore.collection('users').doc(_user!.uid).set(userData);
      print('✅ Basic user document created for: ${_user!.email}');
    } catch (e) {
      print('❌ Error creating basic user document: $e');
      throw Exception('Failed to create user profile');
    }
  }

  // ==================== ADMIN SETUP METHOD ====================

  Future<void> createAdminUserIfNotExists() async {
    try {
      final adminEmail = 'admin@mamhas.com';
      final adminPassword = 'Admin123!';

      print('🛠️ Starting admin user setup...');

      // Check if admin user exists by trying to sign in
      try {
        final result = await _auth.signInWithEmailAndPassword(
          email: adminEmail,
          password: adminPassword,
        );

        if (result.user != null) {
          print('✅ Admin user exists in Auth: ${result.user!.uid}');
          await _ensureAdminDocument(result.user!.uid, adminEmail);
          await _auth.signOut();
          print('✅ Admin user setup completed successfully');
          return;
        }
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          await _createNewAdminUser(adminEmail, adminPassword);
        } else if (e.code == 'wrong-password') {
          print('⚠️ Admin user exists but password is different');
          print('ℹ️ Please reset the admin password in Firebase Console');
        } else {
          print('❌ Error checking admin user: ${e.code} - ${e.message}');
          throw Exception('Admin setup failed: ${e.message}');
        }
      }
    } catch (e) {
      print('❌ Error in admin setup: $e');
      throw Exception('Failed to setup admin user: $e');
    }
  }

  Future<void> _ensureAdminDocument(String uid, String email) async {
    try {
      final userDoc = await _firestore.collection('users').doc(uid).get();

      if (userDoc.exists) {
        // Update existing document to ensure admin role
        await _firestore.collection('users').doc(uid).update({
          'role': 'admin',
          'fullName': 'System Administrator',
          'isActive': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated existing user to admin role');
      } else {
        // Create new admin document
        await _createAdminDocument(uid, email);
      }
    } catch (e) {
      print('❌ Error ensuring admin document: $e');
      rethrow;
    }
  }

  Future<void> _createNewAdminUser(String email, String password) async {
    try {
      print('🔧 Creating new admin user from scratch...');

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        await _createAdminDocument(user.uid, email);
        print('✅ Admin user created successfully');
        print('📧 Email: $email');
        print('🔑 Password: $password');
        print('🆔 UID: ${user.uid}');
      }
    } catch (e) {
      print('❌ Error creating new admin user: $e');
      rethrow;
    }
  }

  Future<void> _createAdminDocument(String uid, String email) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'email': email,
        'role': 'admin',
        'fullName': 'System Administrator',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
      });
      print('✅ Created new admin user document');
    } catch (e) {
      print('❌ Error creating admin document: $e');
      rethrow;
    }
  }

  // ==================== AUTHENTICATION METHODS ====================

  Future<void> login(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      print('🔐 Starting login for: $email');

      // Validate input
      final validationError = _validateLoginInput(email, password);
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Clear any existing session
      await _safeLogout();

      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      _user = userCredential.user;
      print('✅ Firebase auth successful: ${_user!.uid}');

      // Wait for Firestore to be ready
      await Future.delayed(const Duration(milliseconds: 500));

      // Load user data
      await _loadUserData();

      // Validate user role
      if (_userRole == null) {
        throw Exception(
            'User profile not found. Please contact administrator.');
      }

      print('✅ Login completed successfully. Role: $_userRole');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = _getGenericErrorMessage(e, 'login');
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> adminLogin(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      print('🔐 Starting ADMIN login for: $email');

      // Validate input
      final validationError = _validateLoginInput(email, password);
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Clear any existing session
      await _safeLogout();
      await Future.delayed(const Duration(milliseconds: 500));

      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      _user = userCredential.user;
      print('✅ Firebase auth successful: ${_user!.uid}');

      // Wait for Firestore
      await Future.delayed(const Duration(milliseconds: 1000));

      // Load user data with specific admin check
      await _loadUserData();

      // Check if user has admin role
      if (_userRole != 'admin') {
        final currentRole = _userRole ?? 'no role assigned';
        print('❌ User role is "$currentRole", expected "admin"');
        await _safeLogout();
        throw Exception('Access denied: Administrator privileges required.');
      }

      print('🎉 ADMIN LOGIN SUCCESSFUL! Role: $_userRole');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = _getGenericErrorMessage(e, 'admin login');
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> motherLogin(String email, String password) async {
    await login(email, password);
    if (_userRole != 'mother') {
      await _safeLogout();
      throw Exception('Access denied: User is not registered as a mother.');
    }
  }

  Future<void> staffLogin(String email, String password) async {
    await login(email, password);
    if (_userRole != 'physician' && _userRole != 'fpworker') {
      await _safeLogout();
      throw Exception('Access denied: Invalid user role for staff access.');
    }
  }

  String? _validateLoginInput(String email, String password) {
    if (email.isEmpty || password.isEmpty) {
      return 'Email and password are required';
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email.trim())) {
      return 'Please enter a valid email address';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters long';
    }

    return null;
  }

  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Invalid email address format.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'too-many-requests':
        return 'Too many login attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'invalid-credential':
        return 'Invalid login credentials. Please try again.';
      default:
        return 'Authentication failed: ${e.message ?? 'Unknown error'}';
    }
  }

  String _getGenericErrorMessage(dynamic e, String operation) {
    if (e.toString().contains('List<Object?>') ||
        e.toString().contains('PigeonUserDetails')) {
      return 'System configuration error. Please restart the app.';
    }

    if (e.toString().contains('firestore') ||
        e.toString().contains('Firestore')) {
      return 'Database connection error. Please try again.';
    }

    return '$operation failed. Please try again.';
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
    _clearError();

    try {
      // Validate input
      final validationError = _validateMotherRegistration(
          email, password, fullName, age, pregnancyWeek, address, phone);
      if (validationError != null) {
        throw Exception(validationError);
      }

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
        'fullName': fullName.trim(),
        'phone': phone.trim(),
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      // Create mother profile document
      await _firestore.collection('mothers').doc(userId).set({
        'userId': userId,
        'fullName': fullName.trim(),
        'email': email.trim(),
        'age': age,
        'pregnancyWeek': pregnancyWeek,
        'address': address.trim(),
        'phone': phone.trim(),
        'assignedPhysician': null,
        'assignedFPWorker': null,
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      _user = userCredential.user;
      await _loadUserData();

      print('✅ Mother registered successfully: $email');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = 'Registration failed: ${e.toString()}';
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  String? _validateMotherRegistration(
      String email,
      String password,
      String fullName,
      int age,
      int pregnancyWeek,
      String address,
      String phone) {
    if (email.isEmpty ||
        password.isEmpty ||
        fullName.isEmpty ||
        address.isEmpty ||
        phone.isEmpty) {
      return 'All fields are required';
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email.trim())) {
      return 'Please enter a valid email address';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters long';
    }

    if (fullName.length < 2) {
      return 'Full name must be at least 2 characters long';
    }

    if (age < 15 || age > 50) {
      return 'Age must be between 15 and 50';
    }

    if (pregnancyWeek < 0 || pregnancyWeek > 42) {
      return 'Pregnancy week must be between 0 and 42';
    }

    if (!RegExp(r'^[0-9+\-\s()]{10,}$').hasMatch(phone)) {
      return 'Please enter a valid phone number';
    }

    return null;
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
    _clearError();

    try {
      final validationError = _validateStaffRegistration(
          email, password, fullName, specialization, region, phone);
      if (validationError != null) {
        throw Exception(validationError);
      }

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userId = userCredential.user!.uid;
      final now = FieldValue.serverTimestamp();

      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'email': email.trim(),
        'role': 'physician',
        'fullName': fullName.trim(),
        'phone': phone?.trim(),
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      await _firestore.collection('physicians').doc(userId).set({
        'userId': userId,
        'fullName': fullName.trim(),
        'email': email.trim(),
        'specialization': specialization.trim(),
        'region': region.trim(),
        'phone': phone?.trim(),
        'assignedMothers': [],
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      _user = userCredential.user;
      await _loadUserData();
      print('✅ Physician registered successfully: $email');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = 'Physician registration failed: ${e.toString()}';
      _setError(errorMessage);
      throw Exception(errorMessage);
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
    _clearError();

    try {
      final validationError = _validateStaffRegistration(
          email, password, fullName, 'Family Planning', area, phone);
      if (validationError != null) {
        throw Exception(validationError);
      }

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final userId = userCredential.user!.uid;
      final now = FieldValue.serverTimestamp();

      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'email': email.trim(),
        'role': 'fpworker',
        'fullName': fullName.trim(),
        'phone': phone?.trim(),
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      await _firestore.collection('fpworkers').doc(userId).set({
        'userId': userId,
        'fullName': fullName.trim(),
        'email': email.trim(),
        'area': area.trim(),
        'phone': phone?.trim(),
        'assignedMothers': [],
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      _user = userCredential.user;
      await _loadUserData();
      print('✅ FP Worker registered successfully: $email');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = 'FP Worker registration failed: ${e.toString()}';
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  String? _validateStaffRegistration(String email, String password,
      String fullName, String specialization, String region, String? phone) {
    if (email.isEmpty ||
        password.isEmpty ||
        fullName.isEmpty ||
        specialization.isEmpty ||
        region.isEmpty) {
      return 'All required fields must be filled';
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email.trim())) {
      return 'Please enter a valid email address';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters long';
    }

    if (fullName.length < 2) {
      return 'Full name must be at least 2 characters long';
    }

    if (phone != null &&
        phone.isNotEmpty &&
        !RegExp(r'^[0-9+\-\s()]{10,}$').hasMatch(phone)) {
      return 'Please enter a valid phone number';
    }

    return null;
  }

  // ==================== ADMIN USER MANAGEMENT ====================

  Future<void> createStaffUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
    required String specialization,
    required String region,
    String? phone,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Verify admin privileges
      if (!isAdmin) {
        throw Exception('Only administrators can create staff users');
      }

      final validationError = _validateStaffRegistration(
          email, password, fullName, specialization, region, phone);
      if (validationError != null) {
        throw Exception(validationError);
      }

      if (role != 'physician' && role != 'fpworker') {
        throw Exception(
            'Invalid staff role. Must be "physician" or "fpworker"');
      }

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
        'fullName': fullName.trim(),
        'phone': phone?.trim(),
        'createdBy': _user!.uid,
        'createdAt': now,
        'updatedAt': now,
        'isActive': true,
      });

      // Create role-specific document
      if (role == 'physician') {
        await _firestore.collection('physicians').doc(userId).set({
          'userId': userId,
          'fullName': fullName.trim(),
          'email': email.trim(),
          'specialization': specialization.trim(),
          'region': region.trim(),
          'phone': phone?.trim(),
          'assignedMothers': [],
          'createdBy': _user!.uid,
          'createdAt': now,
          'updatedAt': now,
          'isActive': true,
        });
      } else if (role == 'fpworker') {
        await _firestore.collection('fpworkers').doc(userId).set({
          'userId': userId,
          'fullName': fullName.trim(),
          'email': email.trim(),
          'area': region.trim(),
          'phone': phone?.trim(),
          'assignedMothers': [],
          'createdBy': _user!.uid,
          'createdAt': now,
          'updatedAt': now,
          'isActive': true,
        });
      }

      print('✅ Staff user created successfully: $email ($role)');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = 'Staff user creation failed: ${e.toString()}';
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  // ==================== UTILITY METHODS ====================

  Future<void> resetPassword(String email) async {
    _setLoading(true);
    _clearError();

    try {
      if (email.isEmpty) {
        throw Exception('Please enter your email address');
      }

      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email.trim())) {
        throw Exception('Please enter a valid email address');
      }

      await _auth.sendPasswordResetEmail(email: email.trim());
      print('✅ Password reset email sent to: $email');
    } on FirebaseAuthException catch (e) {
      final errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      throw Exception(errorMessage);
    } catch (e) {
      final errorMessage = 'Password reset failed: ${e.toString()}';
      _setError(errorMessage);
      throw Exception(errorMessage);
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await _safeLogout();
  }

  Future<void> _safeLogout() async {
    _setLoading(true);
    try {
      await _auth.signOut();
      _clearUserData();
      print('✅ Logout successful');
    } catch (e) {
      print('❌ Logout error: $e');
      // Even if there's an error, clear local data
      _clearUserData();
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  bool hasRole(String role) {
    return _userRole == role;
  }

  String get displayName {
    if (_userData != null && _userData!['fullName'] != null) {
      return _userData!['fullName']!;
    }
    return _user?.displayName ?? _user?.email?.split('@').first ?? 'User';
  }

  String get userEmail {
    return _user?.email ?? _userData?['email'] ?? 'Unknown';
  }

  bool get isProfileComplete {
    return _userData != null &&
        _userData!['fullName'] != null &&
        _userData!['fullName']!.toString().isNotEmpty;
  }

  // Debug method
  Future<void> debugUserStatus() async {
    final user = _auth.currentUser;
    print('=== USER DEBUG INFO ===');
    print('Logged In: $isLoggedIn');
    print('User: $user');

    if (user != null) {
      print('UID: ${user.uid}');
      print('Email: ${user.email}');
      print('Role: $_userRole');

      try {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        print('Firestore exists: ${doc.exists}');
        if (doc.exists) {
          print('Firestore data: ${doc.data()}');
        }
      } catch (e) {
        print('Firestore error: $e');
      }
    }
    print('=======================');
  }

  // Check if user can access specific features
  bool canAccess(String feature) {
    switch (feature) {
      case 'admin_panel':
        return isAdmin;
      case 'mother_dashboard':
        return isMother;
      case 'physician_dashboard':
        return isPhysician;
      case 'fpworker_dashboard':
        return isFPWorker;
      case 'symptom_tracking':
        return isMother || isPhysician;
      case 'patient_management':
        return isPhysician || isFPWorker || isAdmin;
      default:
        return false;
    }
  }

  // Update user profile
  Future<void> updateProfile(Map<String, dynamic> updates) async {
    if (_user == null) throw Exception('User not logged in');

    try {
      // Remove any fields that shouldn't be updated
      updates.remove('uid');
      updates.remove('role');
      updates.remove('email');
      updates.remove('createdAt');

      updates['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('users').doc(_user!.uid).update(updates);

      // Reload user data
      await _loadUserData();

      print('✅ Profile updated successfully');
    } catch (e) {
      print('❌ Error updating profile: $e');
      throw Exception('Failed to update profile: $e');
    }
  }
}
