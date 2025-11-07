import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PhysicianService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get physician's profile
  Future<Map<String, dynamic>> getPhysicianProfile() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    final doc = await _firestore.collection('physicians').doc(userId).get();
    return doc.data() ?? {};
  }

  // Get assigned mothers (patients)
  Stream<QuerySnapshot> getAssignedMothers() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('mothers')
        .where('assignedPhysician', isEqualTo: userId)
        .snapshots();
  }

  // Get appointments for physician
  Stream<QuerySnapshot> getAppointments() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('appointments')
        .where('physicianId', isEqualTo: userId)
        .orderBy('appointmentDate', descending: false)
        .snapshots();
  }

  // Get appointments for today
  Future<List<Map<String, dynamic>>> getTodayAppointments() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final snapshot = await _firestore
        .collection('appointments')
        .where('physicianId', isEqualTo: userId)
        .where('appointmentDate', isGreaterThanOrEqualTo: startOfDay)
        .where('appointmentDate', isLessThanOrEqualTo: endOfDay)
        .get();

    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  // Approve/reschedule appointment
  Future<void> updateAppointmentStatus(
      String appointmentId, String status) async {
    await _firestore.collection('appointments').doc(appointmentId).update({
      'status': status,
      'updatedAt': DateTime.now(),
    });
  }

  // Get symptom reports for a mother
  Stream<QuerySnapshot> getMotherSymptomReports(String motherId) {
    return _firestore
        .collection('symptom_reports')
        .where('motherId', isEqualTo: motherId)
        .orderBy('reportedAt', descending: true)
        .snapshots();
  }

  // Add clinical note to a report
  Future<void> addClinicalNote(String reportId, String note) async {
    await _firestore.collection('symptom_reports').doc(reportId).update({
      'clinicalNote': note,
      'reviewed': true,
      'reviewedAt': DateTime.now(),
    });
  }

  // Create health report
  Future<void> createHealthReport({
    required String motherId,
    required String reportType,
    required String findings,
    required String recommendations,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('health_reports').add({
      'motherId': motherId,
      'physicianId': userId,
      'reportType': reportType,
      'findings': findings,
      'recommendations': recommendations,
      'createdAt': DateTime.now(),
      'status': 'completed',
    });
  }

  // Get health reports created by physician
  Stream<QuerySnapshot> getHealthReports() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('health_reports')
        .where('physicianId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Send message to mother
  Future<void> sendMessageToMother({
    required String motherId,
    required String message,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('messages').add({
      'senderId': userId,
      'recipientId': motherId,
      'message': message,
      'timestamp': DateTime.now(),
      'read': false,
    });
  }

  // Get conversation with mother
  Stream<QuerySnapshot> getConversationWithMother(String motherId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('messages')
        .where('senderId', whereIn: [userId, motherId])
        .where('recipientId', whereIn: [userId, motherId])
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get dashboard stats
  Future<Map<String, dynamic>> getDashboardStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      final mothers = await _firestore
          .collection('mothers')
          .where('assignedPhysician', isEqualTo: userId)
          .count()
          .get();

      final todayAppointments = await getTodayAppointments();

      final pendingReports = await _firestore
          .collection('symptom_reports')
          .where('reviewed', isEqualTo: false)
          .count()
          .get();

      return {
        'assignedMothers': mothers.count,
        'appointmentsToday': todayAppointments.length,
        'pendingReports': pendingReports.count,
      };
    } catch (e) {
      return {
        'assignedMothers': 0,
        'appointmentsToday': 0,
        'pendingReports': 0,
      };
    }
  }

  // Get mother full details
  Future<Map<String, dynamic>> getMotherDetails(String motherId) async {
    final doc = await _firestore.collection('mothers').doc(motherId).get();
    return {...doc.data() ?? {}, 'id': motherId};
  }
}
