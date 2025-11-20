import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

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

  // Get all users from all collections
  Future<List<Map<String, dynamic>>> getAllUsers() async {
    try {
      final List<Map<String, dynamic>> allUsers = [];

      // Get mothers
      final mothersSnapshot = await _firestore.collection('mothers').get();
      for (var doc in mothersSnapshot.docs) {
        final data = doc.data();
        allUsers.add({
          'id': doc.id,
          'collection': 'mothers',
          'fullName': data['fullName'] ?? 'Unknown Mother',
          'email': data['email'] ?? 'No email',
          'role': 'mother',
          'isActive': data['isActive'] ?? true,
          'assignedPhysician': data['assignedPhysician'],
          'assignedFPWorker': data['assignedFPWorker'],
        });
      }

      // Get physicians
      final physiciansSnapshot =
          await _firestore.collection('physicians').get();
      for (var doc in physiciansSnapshot.docs) {
        final data = doc.data();
        allUsers.add({
          'id': doc.id,
          'collection': 'physicians',
          'fullName': data['fullName'] ?? 'Unknown Physician',
          'email': data['email'] ?? 'No email',
          'role': 'physician',
          'isActive': data['isActive'] ?? true,
          'specialization': data['specialization'],
        });
      }

      // Get FP workers
      final fpWorkersSnapshot = await _firestore.collection('fpworkers').get();
      for (var doc in fpWorkersSnapshot.docs) {
        final data = doc.data();
        allUsers.add({
          'id': doc.id,
          'collection': 'fpworkers',
          'fullName': data['fullName'] ?? 'Unknown FP Worker',
          'email': data['email'] ?? 'No email',
          'role': 'fpworker',
          'isActive': data['isActive'] ?? true,
          'area': data['area'],
        });
      }

      // Get admins from users collection
      final usersSnapshot = await _firestore.collection('users').get();
      for (var doc in usersSnapshot.docs) {
        final data = doc.data();
        final role = data['role'] ?? '';
        if (role == 'admin') {
          allUsers.add({
            'id': doc.id,
            'collection': 'users',
            'fullName': data['fullName'] ?? 'Unknown Admin',
            'email': data['email'] ?? 'No email',
            'role': 'admin',
            'isActive': data['isActive'] ?? true,
          });
        }
      }

      return allUsers;
    } catch (e) {
      print('Error getting all users: $e');
      return [];
    }
  }

  // Delete user from specific collection
  Future<void> deleteUser(
      String userId, String collection, String email) async {
    try {
      // Delete from Firestore collection
      await _firestore.collection(collection).doc(userId).delete();

      print('✅ User deleted from $collection collection');

      // Note: To delete from Firebase Auth, you'll need a Cloud Function
      // as client-side cannot delete other users
    } catch (e) {
      print('❌ Error deleting user: $e');
      rethrow;
    }
  }

  // Get detailed user information by ID and collection
  Future<Map<String, dynamic>?> getUserDetails(
      String userId, String collection) async {
    try {
      final doc = await _firestore.collection(collection).doc(userId).get();
      if (doc.exists) {
        return {...doc.data()!, 'id': doc.id, 'collection': collection};
      }
      return null;
    } catch (e) {
      print('Error getting user details: $e');
      return null;
    }
  }

  // Get mother's name by ID
  Future<String> getMotherName(String motherId) async {
    try {
      final doc = await _firestore.collection('mothers').doc(motherId).get();
      return doc.data()?['fullName'] ?? 'Unknown Mother';
    } catch (e) {
      return 'Unknown Mother';
    }
  }

  // Get alerts with mother names
  Stream<List<Map<String, dynamic>>> getAlertsWithMotherNames() {
    return _firestore
        .collection('alerts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final alertsWithNames = <Map<String, dynamic>>[];

      for (var doc in snapshot.docs) {
        final alert = doc.data();
        final motherId = alert['motherId'];
        String motherName = 'Unknown Mother';

        if (motherId != null) {
          motherName = await getMotherName(motherId);
        }

        alertsWithNames.add({
          'id': doc.id,
          ...alert,
          'motherName': motherName,
        });
      }

      return alertsWithNames;
    });
  }

  // Create emergency alert (for mothers to use)
  Future<void> createEmergencyAlert({
    required String motherId,
    required String message,
    required String severity,
  }) async {
    try {
      await _firestore.collection('alerts').add({
        'motherId': motherId,
        'message': message,
        'severity': severity,
        'isResolved': false,
        'createdAt': FieldValue.serverTimestamp(),
        'resolvedAt': null,
      });
      print('✅ Emergency alert created');
    } catch (e) {
      print('❌ Error creating alert: $e');
      rethrow;
    }
  }

  // Get mother's assigned physician and FP worker
  Future<Map<String, dynamic>> getMotherAssignedProviders(
      String motherId) async {
    try {
      final motherDoc =
          await _firestore.collection('mothers').doc(motherId).get();
      final data = motherDoc.data() ?? {};

      String physicianName = 'Not assigned';
      String fpWorkerName = 'Not assigned';
      String physicianId = data['assignedPhysician'] ?? '';
      String fpWorkerId = data['assignedFPWorker'] ?? '';

      if (physicianId.isNotEmpty) {
        final physicianDoc =
            await _firestore.collection('physicians').doc(physicianId).get();
        physicianName = physicianDoc.data()?['fullName'] ?? 'Unknown Physician';
      }

      if (fpWorkerId.isNotEmpty) {
        final fpWorkerDoc =
            await _firestore.collection('fpworkers').doc(fpWorkerId).get();
        fpWorkerName = fpWorkerDoc.data()?['fullName'] ?? 'Unknown FP Worker';
      }

      return {
        'physicianId': physicianId,
        'physicianName': physicianName,
        'fpWorkerId': fpWorkerId,
        'fpWorkerName': fpWorkerName,
      };
    } catch (e) {
      print('Error getting assigned providers: $e');
      return {
        'physicianId': '',
        'physicianName': 'Not assigned',
        'fpWorkerId': '',
        'fpWorkerName': 'Not assigned',
      };
    }
  }

  // Send message to provider
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String receiverType, // 'physician' or 'fpworker'
    required String message,
    required String messageType, // 'text', 'symptom', 'advice_request'
  }) async {
    try {
      await _firestore.collection('messages').add({
        'senderId': senderId,
        'senderType': 'mother',
        'receiverId': receiverId,
        'receiverType': receiverType,
        'message': message,
        'messageType': messageType,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      print('✅ Message sent successfully');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // Get messages between mother and provider
  Stream<QuerySnapshot> getMessages(String motherId, String providerId) {
    return _firestore
        .collection('messages')
        .where('senderId', whereIn: [motherId, providerId])
        .where('receiverId', whereIn: [motherId, providerId])
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  // Request appointment/checkup
  Future<void> requestAppointment({
    required String motherId,
    required String providerId,
    required String providerType, // 'physician' or 'fpworker'
    required String type, // 'checkup', 'consultation', 'emergency'
    required DateTime preferredDate,
    required String reason,
    String? symptoms,
  }) async {
    try {
      await _firestore.collection('appointments').add({
        'motherId': motherId,
        'providerId': providerId,
        'providerType': providerType,
        'type': type,
        'preferredDate': preferredDate,
        'reason': reason,
        'symptoms': symptoms,
        'status': 'pending', // pending, confirmed, cancelled, completed
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment requested successfully');
    } catch (e) {
      print('❌ Error requesting appointment: $e');
      rethrow;
    }
  }

  // Get mother's appointments
  Stream<QuerySnapshot> getMotherAppointments(String motherId) {
    return _firestore
        .collection('appointments')
        .where('motherId', isEqualTo: motherId)
        .orderBy('preferredDate', descending: false)
        .snapshots();
  }

  // Send symptom report
  Future<void> sendSymptomReport({
    required String motherId,
    required String physicianId,
    required String symptoms,
    required String severity, // mild, moderate, severe
    String? additionalNotes,
  }) async {
    try {
      await _firestore.collection('symptom_reports').add({
        'motherId': motherId,
        'physicianId': physicianId,
        'symptoms': symptoms,
        'severity': severity,
        'additionalNotes': additionalNotes,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'unreviewed', // unreviewed, reviewed, action_required
      });
      print('✅ Symptom report sent successfully');
    } catch (e) {
      print('❌ Error sending symptom report: $e');
      rethrow;
    }
  }

  // Get advice requests
  Stream<QuerySnapshot> getMotherAdviceRequests(String motherId) {
    return _firestore
        .collection('messages')
        .where('senderId', isEqualTo: motherId)
        .where('messageType', isEqualTo: 'advice_request')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Request advice from provider
  Future<void> requestAdvice({
    required String motherId,
    required String providerId,
    required String providerType,
    required String question,
    String? category, // pregnancy, nutrition, health, general
  }) async {
    try {
      await _firestore.collection('messages').add({
        'senderId': motherId,
        'senderType': 'mother',
        'receiverId': providerId,
        'receiverType': providerType,
        'message': question,
        'messageType': 'advice_request',
        'category': category,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      print('✅ Advice request sent successfully');
    } catch (e) {
      print('❌ Error requesting advice: $e');
      rethrow;
    }
  }

  // Get mother's symptom reports
  Stream<QuerySnapshot> getMotherSymptomReports(String motherId) {
    return _firestore
        .collection('symptom_reports')
        .where('motherId', isEqualTo: motherId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Update appointment status
  Future<void> updateAppointmentStatus(
      String appointmentId, String status) async {
    try {
      await _firestore.collection('appointments').doc(appointmentId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment status updated to $status');
    } catch (e) {
      print('❌ Error updating appointment status: $e');
      rethrow;
    }
  }

  // Cancel appointment
  Future<void> cancelAppointment(String appointmentId) async {
    try {
      await _firestore.collection('appointments').doc(appointmentId).update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment cancelled');
    } catch (e) {
      print('❌ Error cancelling appointment: $e');
      rethrow;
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

  // Get physician name by ID
  Future<String> getPhysicianName(String physicianId) async {
    try {
      final doc =
          await _firestore.collection('physicians').doc(physicianId).get();
      return doc.data()?['fullName'] ?? 'Unknown Physician';
    } catch (e) {
      return 'Unknown Physician';
    }
  }

  // Get FP worker name by ID
  Future<String> getFPWorkerName(String fpWorkerId) async {
    try {
      final doc =
          await _firestore.collection('fpworkers').doc(fpWorkerId).get();
      return doc.data()?['fullName'] ?? 'Unknown FP Worker';
    } catch (e) {
      return 'Unknown FP Worker';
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

  // Get alerts (legacy method - keep for compatibility)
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
