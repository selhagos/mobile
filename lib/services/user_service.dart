import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get all mothers
  Stream<QuerySnapshot> getMothers() {
    return _firestore.collection('mothers').snapshots();
  }

  // Get all physicians
  Stream<QuerySnapshot> getPhysicians() {
    return _firestore.collection('physicians').snapshots();
  }

  // Get all FP workers
  Stream<QuerySnapshot> getFPWorkers() {
    return _firestore.collection('fpworkers').snapshots();
  }

  // Get all users
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    } catch (e) {
      print('Error getting users: $e');
      return [];
    }
  }

  // Assign physician to mother
  Future<void> assignPhysicianToMother(
      String motherId, String physicianId) async {
    try {
      await _firestore.collection('mothers').doc(motherId).update({
        'assignedPhysician': physicianId,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      print('✅ Physician assigned to mother');
    } catch (e) {
      print('❌ Error assigning physician: $e');
      rethrow;
    }
  }

  // Assign FP worker to mother
  Future<void> assignFPWorkerToMother(
      String motherId, String fpWorkerId) async {
    try {
      await _firestore.collection('mothers').doc(motherId).update({
        'assignedFPWorker': fpWorkerId,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      print('✅ FP Worker assigned to mother');
    } catch (e) {
      print('❌ Error assigning FP worker: $e');
      rethrow;
    }
  }

  // Get dashboard stats
  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final mothers = await _firestore.collection('mothers').get();
      final physicians = await _firestore.collection('physicians').get();
      final fpWorkers = await _firestore.collection('fpworkers').get();
      final alerts = await _firestore
          .collection('alerts')
          .where('isResolved', isEqualTo: false)
          .get();

      return {
        'totalMothers': mothers.docs.length,
        'totalPhysicians': physicians.docs.length,
        'totalFPWorkers': fpWorkers.docs.length,
        'activeAlerts': alerts.docs.length,
      };
    } catch (e) {
      print('Error getting stats: $e');
      return {
        'totalMothers': 0,
        'totalPhysicians': 0,
        'totalFPWorkers': 0,
        'activeAlerts': 0,
      };
    }
  }

  // Get alerts
  Stream<QuerySnapshot> getAlerts() {
    return _firestore
        .collection('alerts')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Resolve alert
  Future<void> resolveAlert(String alertId) async {
    try {
      await _firestore.collection('alerts').doc(alertId).update({
        'isResolved': true,
        'resolvedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Alert resolved');
    } catch (e) {
      print('❌ Error resolving alert: $e');
      rethrow;
    }
  }
}
