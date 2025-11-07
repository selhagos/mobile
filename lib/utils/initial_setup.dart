import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InitialSetup {
  // ✅ Class name without underscore
  static Future<void> setupAdminUser() async {
    final FirebaseAuth auth = FirebaseAuth.instance;
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      // Create admin user in Firebase Auth
      UserCredential userCredential = await auth.createUserWithEmailAndPassword(
        email: 'admin@mamhas.com',
        password: 'Admin123!',
      );

      // Create admin document in Firestore
      await firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'email': 'admin@mamhas.com',
        'role': 'admin',
        'name': 'System Administrator',
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active',
      });

      // Store admin credentials in system config
      await firestore.collection('system_config').doc('admin_credentials').set({
        'admin_email': 'admin@mamhas.com',
        'system_name': 'MAMHAS',
        'setup_completed': true,
      });

      print('✅ Admin user setup completed successfully');
      print('📧 Email: admin@mamhas.com');
      print('🔑 Password: Admin123!');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        print('ℹ️ Admin user already exists in Authentication');

        // Check if user document exists
        final users = await firestore
            .collection('users')
            .where('email', isEqualTo: 'admin@mamhas.com')
            .get();

        if (users.docs.isEmpty) {
          // Get the existing user
          final user = auth.currentUser ??
              (await auth.signInWithEmailAndPassword(
                      email: 'admin@mamhas.com', password: 'Admin123!'))
                  .user;

          if (user != null) {
            await firestore.collection('users').doc(user.uid).set({
              'uid': user.uid,
              'email': 'admin@mamhas.com',
              'role': 'admin',
              'name': 'System Administrator',
              'createdAt': FieldValue.serverTimestamp(),
              'status': 'active',
            });
            print('✅ Admin user document created for existing auth user');
          }
        } else {
          print('✅ Admin user document already exists');
        }
      } else {
        print('❌ Admin setup failed: ${e.message}');
      }
    } catch (e) {
      print('❌ Unexpected error during setup: $e');
    }
  }
}
