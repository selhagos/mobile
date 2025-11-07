import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FPWorkerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get FP worker's profile
  Future<Map<String, dynamic>> getFPWorkerProfile() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    final doc = await _firestore.collection('fpworkers').doc(userId).get();
    return doc.data() ?? {};
  }

  // Get assigned mothers
  Stream<QuerySnapshot> getAssignedMothers() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('mothers')
        .where('assignedFPWorker', isEqualTo: userId)
        .snapshots();
  }

  // Record home visit
  Future<void> recordHomeVisit({
    required String motherId,
    required DateTime visitDate,
    required String findings,
    required String recommendations,
    required List<String> healthEducationTopics,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('home_visits').add({
      'motherId': motherId,
      'fpWorkerId': userId,
      'visitDate': visitDate,
      'findings': findings,
      'recommendations': recommendations,
      'healthEducationTopics': healthEducationTopics,
      'createdAt': DateTime.now(),
    });
  }

  // Get home visits
  Stream<QuerySnapshot> getHomeVisits() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore
        .collection('home_visits')
        .where('fpWorkerId', isEqualTo: userId)
        .orderBy('visitDate', descending: true)
        .snapshots();
  }

  // Get home visits for specific mother
  Stream<QuerySnapshot> getMotherHomeVisits(String motherId) {
    return _firestore
        .collection('home_visits')
        .where('motherId', isEqualTo: motherId)
        .orderBy('visitDate', descending: true)
        .snapshots();
  }

  // Create health education material
  Future<void> createHealthMaterial({
    required String title,
    required String content,
    required String topic,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('health_materials').add({
      'title': title,
      'content': content,
      'topic': topic,
      'createdBy': userId,
      'createdAt': DateTime.now(),
    });
  }

  // Get health materials
  Stream<QuerySnapshot> getHealthMaterials() {
    return _firestore
        .collection('health_materials')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Schedule follow-up
  Future<void> scheduleFollowUp({
    required String motherId,
    required DateTime followUpDate,
    required String notes,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await _firestore.collection('follow_ups').add({
      'motherId': motherId,
      'fpWorkerId': userId,
      'followUpDate': followUpDate,
      'notes': notes,
      'createdAt': DateTime.now(),
      'completed': false,
    });
  }

  // Get pending follow-ups
  Future<List<Map<String, dynamic>>> getPendingFollowUps() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    final snapshot = await _firestore
        .collection('follow_ups')
        .where('fpWorkerId', isEqualTo: userId)
        .where('completed', isEqualTo: false)
        .orderBy('followUpDate')
        .get();

    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  // Get dashboard stats
  Future<Map<String, dynamic>> getDashboardStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      final mothers = await _firestore
          .collection('mothers')
          .where('assignedFPWorker', isEqualTo: userId)
          .count()
          .get();

      final visits = await _firestore
          .collection('home_visits')
          .where('fpWorkerId', isEqualTo: userId)
          .count()
          .get();

      final followUps = await _firestore
          .collection('follow_ups')
          .where('fpWorkerId', isEqualTo: userId)
          .where('completed', isEqualTo: false)
          .count()
          .get();

      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);
      final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

      final todayVisits = await _firestore
          .collection('home_visits')
          .where('fpWorkerId', isEqualTo: userId)
          .where('visitDate', isGreaterThanOrEqualTo: startOfToday)
          .where('visitDate', isLessThanOrEqualTo: endOfToday)
          .count()
          .get();

      return {
        'mothersUnderCare': mothers.count,
        'homeVisits': visits.count,
        'followUpsNeeded': followUps.count,
        'todaysVisits': todayVisits.count,
      };
    } catch (e) {
      return {
        'mothersUnderCare': 0,
        'homeVisits': 0,
        'followUpsNeeded': 0,
        'todaysVisits': 0,
      };
    }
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

  // Get mother details
  Future<Map<String, dynamic>> getMotherDetails(String motherId) async {
    final doc = await _firestore.collection('mothers').doc(motherId).get();
    return {...doc.data() ?? {}, 'id': motherId};
  }
}
