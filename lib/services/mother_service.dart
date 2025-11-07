import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MotherService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current mother's profile
  Future<Map<String, dynamic>> getMotherProfile() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    final doc = await _firestore.collection('mothers').doc(userId).get();
    return doc.data() ?? {};
  }

  // Stream mother profile updates
  Stream<DocumentSnapshot> getMotherProfileStream() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore.collection('mothers').doc(userId).snapshots();
  }

  // Get assigned physician info
  Future<Map<String, dynamic>?> getAssignedPhysician() async {
    final profile = await getMotherProfile();
    final physicianId = profile['assignedPhysician'];
    if (physicianId == null) return null;

    final doc =
        await _firestore.collection('physicians').doc(physicianId).get();
    return doc.data();
  }

  // Get assigned FP worker info
  Future<Map<String, dynamic>?> getAssignedFPWorker() async {
    final profile = await getMotherProfile();
    final fpWorkerId = profile['assignedFPWorker'];
    if (fpWorkerId == null) return null;

    final doc = await _firestore.collection('fpworkers').doc(fpWorkerId).get();
    return doc.data();
  }

  // Get appointments for current mother
  Stream<QuerySnapshot> getAppointments() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('appointments')
        .where('motherId', isEqualTo: userId)
        .orderBy('appointmentDate', descending: false)
        .snapshots();
  }

  // Book appointment
  Future<void> bookAppointment({
    required String physicianId,
    required DateTime appointmentDate,
    required String appointmentType,
    required String notes,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('appointments').add({
      'motherId': userId,
      'physicianId': physicianId,
      'appointmentDate': appointmentDate,
      'appointmentType': appointmentType,
      'notes': notes,
      'status': 'pending',
      'createdAt': DateTime.now(),
    });
  }

  // Report symptoms
  Future<void> reportSymptoms({
    required List<String> symptoms,
    required String severity,
    required String description,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('symptom_reports').add({
      'motherId': userId,
      'symptoms': symptoms,
      'severity': severity,
      'description': description,
      'reportedAt': DateTime.now(),
      'reviewed': false,
    });
  }

  // Get symptom reports
  Stream<QuerySnapshot> getSymptomReports() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('symptom_reports')
        .where('motherId', isEqualTo: userId)
        .orderBy('reportedAt', descending: true)
        .snapshots();
  }

  // Send message
  Future<void> sendMessage({
    required String recipientId,
    required String message,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('messages').add({
      'senderId': userId,
      'recipientId': recipientId,
      'message': message,
      'timestamp': DateTime.now(),
      'read': false,
    });
  }

  // Get conversation
  Stream<QuerySnapshot> getConversation(String otherUserId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('messages')
        .where('senderId', whereIn: [userId, otherUserId])
        .where('recipientId', whereIn: [userId, otherUserId])
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get emergency contacts
  Future<Map<String, dynamic>> getEmergencyContacts() async {
    final physician = await getAssignedPhysician();
    final fpWorker = await getAssignedFPWorker();

    return {
      'physician': physician,
      'fpWorker': fpWorker,
    };
  }

  // Report emergency
  Future<void> reportEmergency(String description) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('alerts').add({
      'motherId': userId,
      'message': description,
      'severity': 'Critical',
      'createdAt': DateTime.now(),
      'isResolved': false,
    });
  }
}
