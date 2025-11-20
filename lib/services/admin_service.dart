import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ✅ ADD THIS FUNCTION - Check if user is admin
  static Future<bool> isUserAdmin(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (doc.exists) {
        final role = doc.data()?['role'] ?? 'user';
        return role == 'admin';
      }
      return false;
    } catch (e) {
      print('❌ Error checking admin role: $e');
      return false;
    }
  }

  // ✅ ADD THIS FUNCTION - Get admin user data
  static Future<Map<String, dynamic>?> getAdminUser(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (doc.exists && doc.data()?['role'] == 'admin') {
        return doc.data();
      }
      return null;
    } catch (e) {
      print('❌ Error fetching admin user: $e');
      return null;
    }
  }

  // ✅ ADD THIS FUNCTION - Create admin user if doesn't exist
  static Future<void> createAdminUserIfNotExists() async {
    const adminEmail = 'admin@mamhas.com';
    const adminPassword = 'Admin123!'; // Strong password

    try {
      print('🛠️ Setting up admin user...');

      // Check if admin user exists in Auth
      final methods =
          await FirebaseAuth.instance.fetchSignInMethodsForEmail(adminEmail);

      if (methods.isEmpty) {
        // Create new admin user
        final UserCredential userCredential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: adminEmail,
          password: adminPassword,
        );

        // Create admin document in Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set({
          'email': adminEmail,
          'role': 'admin',
          'name': 'System Administrator',
          'createdAt': FieldValue.serverTimestamp(),
          'userType': 'admin',
          'status': 'active',
        });

        print('✅ Admin user created successfully');
        print('📧 Email: $adminEmail');
        print('🔑 Password: $adminPassword');
        print('🆔 UID: ${userCredential.user!.uid}');
      } else {
        print('ℹ️ Admin user already exists in Auth');

        // Try to sign in to get the UID and update Firestore
        try {
          final tempUser = await FirebaseAuth.instance
              .signInWithEmailAndPassword(
                  email: adminEmail, password: adminPassword);

          // Create/update Firestore document
          await FirebaseFirestore.instance
              .collection('users')
              .doc(tempUser.user!.uid)
              .set({
            'email': adminEmail,
            'role': 'admin',
            'name': 'System Administrator',
            'createdAt': FieldValue.serverTimestamp(),
            'userType': 'admin',
            'status': 'active',
          }, SetOptions(merge: true));

          print('✅ Admin user document updated in Firestore');
          await FirebaseAuth.instance.signOut();
        } catch (signInError) {
          print('⚠️ Could not sign in to update Firestore: $signInError');
          print(
              'ℹ️ You may need to reset the admin password in Firebase Console');
        }
      }
    } catch (e) {
      print('❌ Error in createAdminUserIfNotExists: $e');
    }
  }

  // ✅ YOUR EXISTING FUNCTIONS (keep these)

  // Create staff user (physician or fp_worker)
  Future<void> createStaffUser({
    required String email,
    required String password,
    required String name,
    required String role,
    required String specialization,
    required String healthCenter,
    String? phone,
  }) async {
    try {
      final adminUser = _auth.currentUser;
      if (adminUser == null) throw Exception('Admin not logged in');

      // Verify admin role using our new function
      final isAdmin = await isUserAdmin(adminUser.uid);
      if (!isAdmin) {
        throw Exception('Only admin can create staff users');
      }

      // Create user in Firebase Auth
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // Create user document in Firestore
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'email': email,
        'role': role,
        'name': name,
        'phone': phone,
        'specialization': specialization,
        'healthCenter': healthCenter,
        'createdBy': adminUser.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active',
      });
    } on FirebaseAuthException catch (e) {
      throw Exception('User creation failed: ${e.message}');
    }
  }

  // Get all staff users
  Stream<QuerySnapshot> getStaffUsers() {
    return _firestore
        .collection('users')
        .where('role', whereIn: ['physician', 'fp_worker']).snapshots();
  }

  // Get all mothers
  Stream<QuerySnapshot> getMothers() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'mother')
        .snapshots();
  }

  // Deactivate user
  Future<void> deactivateUser(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'status': 'inactive',
    });
  }

  // Activate user
  Future<void> activateUser(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'status': 'active',
    });
  }
}
