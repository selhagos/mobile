import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

      // Verify admin role
      final adminDoc =
          await _firestore.collection('users').doc(adminUser.uid).get();

      if (!adminDoc.exists || adminDoc.data()!['role'] != 'admin') {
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
