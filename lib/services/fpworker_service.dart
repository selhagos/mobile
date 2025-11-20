import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FPWorkerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Safe data utility methods
  String _safeString(dynamic value, [String defaultValue = '']) {
    return value?.toString() ?? defaultValue;
  }

  int _safeInt(dynamic value, [int defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  bool _safeBool(dynamic value, [bool defaultValue = false]) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    return defaultValue;
  }

  List<String> _safeStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return [];
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // ✅ NEW: Get messages with mother using new chat structure
  Stream<QuerySnapshot> getMessagesWithMother(String motherId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }

    final chatId = _getChatId(userId, motherId);

    print('💬 FP Worker $userId fetching messages with mother: $motherId');

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .handleError((error) {
      print('❌ Error in messages stream: $error');
      return const Stream.empty();
    });
  }

  // ✅ NEW: Get latest message with mother for preview using new chat structure
  Stream<QuerySnapshot> getLatestMessageWithMother(String motherId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const Stream.empty();

    final chatId = _getChatId(userId, motherId);

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .handleError((error) {
      print('❌ Error in latest message stream: $error');
      return const Stream.empty();
    });
  }

  // ✅ NEW: Send message to mother using new chat structure
  Future<void> sendMessageToMother(String motherId, String message) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    try {
      final fpWorkerProfile = await getFPWorkerProfile();
      final chatId = _getChatId(userId, motherId);
      final timestamp = FieldValue.serverTimestamp();

      // Get mother details for the message
      final motherDoc =
          await _firestore.collection('mothers').doc(motherId).get();
      final motherData = motherDoc.data() ?? {};
      final motherName = motherData['fullName'] ?? 'Unknown Mother';

      // Create message document
      final messageData = {
        'senderId': userId,
        'senderName': _safeString(fpWorkerProfile['fullName'], 'FP Worker'),
        'senderType': 'fpworker',
        'receiverId': motherId,
        'receiverType': 'mother',
        'message': message,
        'timestamp': timestamp,
        'read': false,
      };

      // Add message to chat collection
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add(messageData);

      // Update chat metadata
      await _firestore.collection('chats').doc(chatId).set({
        'lastMessage': message,
        'lastMessageTime': timestamp,
        'participants': {
          userId: {
            'name': _safeString(fpWorkerProfile['fullName'], 'FP Worker'),
            'type': 'fpworker',
          },
          motherId: {
            'name': motherName,
            'type': 'mother',
          },
        },
        'updatedAt': timestamp,
      }, SetOptions(merge: true));

      print('✅ FP Worker sent message to mother: $motherId');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // ✅ NEW: Mark all messages as read for a chat using new structure
  Future<void> markAllMessagesAsRead(String motherId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    try {
      final chatId = _getChatId(userId, motherId);

      // Get all unread messages from mother
      final unreadMessages = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('senderId', isEqualTo: motherId)
          .where('read', isEqualTo: false)
          .get();

      // Batch update to mark as read
      final batch = _firestore.batch();
      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {'read': true});
      }

      if (unreadMessages.docs.isNotEmpty) {
        await batch.commit();
        print(
            '✅ ${unreadMessages.docs.length} messages marked as read for chat: $chatId');
      }
    } catch (e) {
      print('❌ Error marking all messages as read: $e');
    }
  }

  // ✅ NEW: Helper method for consistent chat ID generation
  String _getChatId(String id1, String id2) {
    final ids = [id1, id2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  // Get FP worker's profile
  Future<Map<String, dynamic>> getFPWorkerProfile() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      final doc = await _firestore.collection('fpworkers').doc(userId).get();
      final data = doc.data() ?? {};
      print(
          '✅ FP Worker profile loaded: ${_safeString(data['fullName'], 'Unknown')}');
      return data;
    } catch (e) {
      print('❌ Error getting FP worker profile: $e');
      return {};
    }
  }

  // Stream FP worker profile updates
  Stream<DocumentSnapshot> getFPWorkerProfileStream() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }
    return _firestore.collection('fpworkers').doc(userId).snapshots();
  }

  // Get assigned mothers
  Stream<QuerySnapshot> getAssignedMothers() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return const Stream.empty();
    }

    print('👩‍⚕️ FP Worker $userId fetching assigned mothers');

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
    String? motherCondition,
    String? vitalSigns,
    String? followUpRequired,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    try {
      final fpWorkerProfile = await getFPWorkerProfile();

      await _firestore.collection('home_visits').add({
        'motherId': motherId,
        'fpWorkerId': userId,
        'visitDate': Timestamp.fromDate(visitDate),
        'findings': findings,
        'recommendations': recommendations,
        'healthEducationTopics': healthEducationTopics,
        'motherCondition': motherCondition,
        'vitalSigns': vitalSigns,
        'followUpRequired': followUpRequired,
        'createdAt': FieldValue.serverTimestamp(),
        'fpWorkerName': _safeString(fpWorkerProfile['fullName'], 'FP Worker'),
        'status': 'completed',
      });

      print('✅ Home visit recorded for mother: $motherId');
    } catch (e) {
      print('❌ Error recording home visit: $e');
      rethrow;
    }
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
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const Stream.empty();

    return _firestore
        .collection('home_visits')
        .where('motherId', isEqualTo: motherId)
        .where('fpWorkerId', isEqualTo: userId)
        .orderBy('visitDate', descending: true)
        .snapshots();
  }

  // Create health education material
  Future<void> createHealthMaterial({
    required String title,
    required String content,
    required String topic,
    required String category,
    String? targetAudience,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    try {
      final fpWorkerProfile = await getFPWorkerProfile();

      await _firestore.collection('health_materials').add({
        'title': title,
        'content': content,
        'topic': topic,
        'category': category,
        'targetAudience': targetAudience ?? 'all_mothers',
        'createdBy': userId,
        'createdByName': _safeString(fpWorkerProfile['fullName'], 'FP Worker'),
        'createdAt': FieldValue.serverTimestamp(),
        'isActive': true,
      });

      print('✅ Health material created: $title');
    } catch (e) {
      print('❌ Error creating health material: $e');
      rethrow;
    }
  }

  // Get health materials
  Stream<QuerySnapshot> getHealthMaterials() {
    return _firestore
        .collection('health_materials')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get health materials by category
  Stream<QuerySnapshot> getHealthMaterialsByCategory(String category) {
    return _firestore
        .collection('health_materials')
        .where('category', isEqualTo: category)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Schedule follow-up
  Future<void> scheduleFollowUp({
    required String motherId,
    required DateTime followUpDate,
    required String notes,
    required String reason,
    String? priority,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    try {
      final fpWorkerProfile = await getFPWorkerProfile();

      await _firestore.collection('follow_ups').add({
        'motherId': motherId,
        'fpWorkerId': userId,
        'followUpDate': Timestamp.fromDate(followUpDate),
        'notes': notes,
        'reason': reason,
        'priority': priority ?? 'medium',
        'createdAt': FieldValue.serverTimestamp(),
        'completed': false,
        'fpWorkerName': _safeString(fpWorkerProfile['fullName'], 'FP Worker'),
        'status': 'scheduled',
      });

      print('✅ Follow-up scheduled for mother: $motherId');
    } catch (e) {
      print('❌ Error scheduling follow-up: $e');
      rethrow;
    }
  }

  // Get pending follow-ups
  Future<List<Map<String, dynamic>>> getPendingFollowUps() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('follow_ups')
          .where('fpWorkerId', isEqualTo: userId)
          .where('completed', isEqualTo: false)
          .orderBy('followUpDate', descending: false)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = data['followUpDate'];
        return {
          'id': doc.id,
          ...data,
          'followUpDate':
              timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
          'motherId': _safeString(data['motherId']),
          'notes': _safeString(data['notes'], 'Follow-up needed'),
          'reason': _safeString(data['reason'], 'General follow-up'),
          'priority': _safeString(data['priority'], 'medium'),
          'completed': _safeBool(data['completed'], false),
        };
      }).toList();
    } catch (e) {
      print('❌ Error getting pending follow-ups: $e');
      return [];
    }
  }

  // Get all follow-ups
  Stream<QuerySnapshot> getAllFollowUps() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const Stream.empty();

    return _firestore
        .collection('follow_ups')
        .where('fpWorkerId', isEqualTo: userId)
        .orderBy('followUpDate', descending: true)
        .snapshots();
  }

  // Mark follow-up as completed
  Future<void> completeFollowUp(
      String followUpId, String completionNotes) async {
    try {
      await _firestore.collection('follow_ups').doc(followUpId).update({
        'completed': true,
        'completionNotes': completionNotes,
        'completedAt': FieldValue.serverTimestamp(),
        'status': 'completed',
      });
      print('✅ Follow-up marked as completed: $followUpId');
    } catch (e) {
      print('❌ Error completing follow-up: $e');
      rethrow;
    }
  }

  // Send family planning advice to mother
  Future<void> sendFamilyPlanningAdvice({
    required String motherId,
    required String advice,
    required String type,
    String? method,
    String? duration,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    try {
      final fpWorkerProfile = await getFPWorkerProfile();

      await _firestore.collection('family_planning_advice').add({
        'motherId': motherId,
        'fpWorkerId': userId,
        'advice': advice,
        'type': type,
        'method': method,
        'duration': duration,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'fpWorkerName': _safeString(fpWorkerProfile['fullName'], 'FP Worker'),
        'status': 'active',
      });

      print('✅ Family planning advice sent to mother: $motherId');
    } catch (e) {
      print('❌ Error sending family planning advice: $e');
      rethrow;
    }
  }

  // Get sent family planning advice
  Stream<QuerySnapshot> getSentFamilyPlanningAdvice() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const Stream.empty();

    return _firestore
        .collection('family_planning_advice')
        .where('fpWorkerId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get family planning advice for specific mother
  Stream<QuerySnapshot> getMotherFamilyPlanningAdvice(String motherId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const Stream.empty();

    return _firestore
        .collection('family_planning_advice')
        .where('fpWorkerId', isEqualTo: userId)
        .where('motherId', isEqualTo: motherId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Get conversation (legacy method - kept for compatibility)
  Stream<QuerySnapshot> getConversation(String otherUserId) {
    return getMessagesWithMother(otherUserId);
  }

  // Send message (legacy method - kept for compatibility)
  Future<void> sendMessage({
    required String recipientId,
    required String message,
  }) async {
    return sendMessageToMother(recipientId, message);
  }

  // Get dashboard stats
  Future<Map<String, dynamic>> getDashboardStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      print('📊 FP Worker $userId fetching dashboard stats');

      // Get assigned mothers count
      final mothersSnapshot = await _firestore
          .collection('mothers')
          .where('assignedFPWorker', isEqualTo: userId)
          .get();
      final assignedMothersCount = mothersSnapshot.docs.length;

      // Get home visits count
      final visitsSnapshot = await _firestore
          .collection('home_visits')
          .where('fpWorkerId', isEqualTo: userId)
          .get();
      final homeVisitsCount = visitsSnapshot.docs.length;

      // Get pending follow-ups count
      final followUpsSnapshot = await _firestore
          .collection('follow_ups')
          .where('fpWorkerId', isEqualTo: userId)
          .where('completed', isEqualTo: false)
          .get();
      final pendingFollowUpsCount = followUpsSnapshot.docs.length;

      // Get today's visits count
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);
      final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

      final todayVisitsSnapshot = await _firestore
          .collection('home_visits')
          .where('fpWorkerId', isEqualTo: userId)
          .where('visitDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday))
          .where('visitDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endOfToday))
          .get();
      final todaysVisitsCount = todayVisitsSnapshot.docs.length;

      // Get unread messages count using new chat structure
      final unreadMessagesCount = await getUnreadMessagesCount();

      final stats = {
        'mothersUnderCare': assignedMothersCount,
        'homeVisits': homeVisitsCount,
        'followUpsNeeded': pendingFollowUpsCount,
        'todaysVisits': todaysVisitsCount,
        'unreadMessages': unreadMessagesCount,
      };

      print('✅ Dashboard stats: $stats');
      return stats;
    } catch (e) {
      print('❌ Error getting dashboard stats: $e');
      return {
        'mothersUnderCare': 0,
        'homeVisits': 0,
        'followUpsNeeded': 0,
        'todaysVisits': 0,
        'unreadMessages': 0,
      };
    }
  }

  // Get mother details
  Future<Map<String, dynamic>> getMotherDetails(String motherId) async {
    try {
      final doc = await _firestore.collection('mothers').doc(motherId).get();
      final data = doc.data() ?? {};
      final safeData = {
        'id': doc.id,
        'fullName': _safeString(data['fullName'], 'Unknown Mother'),
        'age': _safeInt(data['age']),
        'pregnancyWeek': _safeInt(data['pregnancyWeek']),
        'phone': _safeString(data['phone']),
        'email': _safeString(data['email']),
        'address': _safeString(data['address']),
        ...data,
      };
      print('✅ Mother details loaded: ${safeData['fullName']}');
      return safeData;
    } catch (e) {
      print('❌ Error getting mother details: $e');
      return {
        'id': motherId,
        'fullName': 'Unknown Mother',
        'age': 0,
        'pregnancyWeek': 0,
      };
    }
  }

  // Get unread messages count using new chat structure
  Future<int> getUnreadMessagesCount() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return 0;

    try {
      // Get all chats where FP worker is a participant
      final chatsSnapshot = await _firestore
          .collection('chats')
          .where('participants.$userId.type', isEqualTo: 'fpworker')
          .get();

      int totalUnread = 0;

      for (final chatDoc in chatsSnapshot.docs) {
        final unreadMessages = await _firestore
            .collection('chats')
            .doc(chatDoc.id)
            .collection('messages')
            .where('senderId', isNotEqualTo: userId) // Messages from others
            .where('read', isEqualTo: false)
            .get();

        totalUnread += unreadMessages.docs.length;
      }

      print('📨 FP Worker has $totalUnread unread messages');
      return totalUnread;
    } catch (e) {
      print('❌ Error getting unread messages count: $e');
      return 0;
    }
  }

  // Mark message as read (kept for compatibility)
  Future<void> markMessageAsRead(String messageId) async {
    try {
      // This would need to be updated to work with new chat structure
      // For now, we'll use the new markAllMessagesAsRead method
      print('ℹ️ Use markAllMessagesAsRead method for new chat structure');
    } catch (e) {
      print('❌ Error marking message as read: $e');
      rethrow;
    }
  }

  // Mark messages as read in a chat (kept for compatibility)
  Future<void> markMessagesAsRead(String chatId, String currentUserId) async {
    try {
      // This would need to be updated to work with new chat structure
      // For now, we'll use the new markAllMessagesAsRead method
      print('ℹ️ Use markAllMessagesAsRead method for new chat structure');
    } catch (e) {
      print('❌ Error marking messages as read: $e');
      rethrow;
    }
  }

  // Update FP worker profile
  Future<void> updateProfile(Map<String, dynamic> updates) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    try {
      await _firestore.collection('fpworkers').doc(userId).update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ FP Worker profile updated successfully');
    } catch (e) {
      print('❌ Error updating FP worker profile: $e');
      rethrow;
    }
  }

  // Get mothers with recent activity
  Future<List<Map<String, dynamic>>> getMothersWithActivity() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    try {
      final mothersSnapshot = await _firestore
          .collection('mothers')
          .where('assignedFPWorker', isEqualTo: userId)
          .get();

      final List<Map<String, dynamic>> mothersWithActivity = [];

      for (final motherDoc in mothersSnapshot.docs) {
        final motherId = motherDoc.id;
        final motherData = motherDoc.data();

        // Get recent home visits count (last 30 days)
        final visitsSnapshot = await _firestore
            .collection('home_visits')
            .where('motherId', isEqualTo: motherId)
            .where('visitDate',
                isGreaterThanOrEqualTo: Timestamp.fromDate(
                    DateTime.now().subtract(const Duration(days: 30))))
            .get();

        // Get pending follow-ups
        final followUpsSnapshot = await _firestore
            .collection('follow_ups')
            .where('motherId', isEqualTo: motherId)
            .where('completed', isEqualTo: false)
            .get();

        // Get latest message using new chat structure
        final chatId = _getChatId(userId, motherId);
        final latestMessageSnapshot = await _firestore
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();

        String? lastMessage;
        if (latestMessageSnapshot.docs.isNotEmpty) {
          lastMessage =
              _safeString(latestMessageSnapshot.docs.first.data()['message']);
        }

        mothersWithActivity.add({
          ...motherData,
          'id': motherId,
          'fullName': _safeString(motherData['fullName'], 'Unknown Mother'),
          'age': _safeInt(motherData['age']),
          'pregnancyWeek': _safeInt(motherData['pregnancyWeek']),
          'recentVisitsCount': visitsSnapshot.docs.length,
          'pendingFollowUps': followUpsSnapshot.docs.length,
          'lastActivity': visitsSnapshot.docs.isNotEmpty
              ? (visitsSnapshot.docs.first.data()['visitDate'] as Timestamp?)
              : null,
          'lastMessage': lastMessage,
          'hasUnreadMessages': await _hasUnreadMessages(motherId),
        });
      }

      // Sort by most recent activity
      mothersWithActivity.sort((a, b) {
        final aTime = a['lastActivity'] as Timestamp?;
        final bTime = b['lastActivity'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

      return mothersWithActivity;
    } catch (e) {
      print('❌ Error getting mothers with activity: $e');
      return [];
    }
  }

  // Check if there are unread messages from a specific mother using new structure
  Future<bool> _hasUnreadMessages(String motherId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return false;

    try {
      final chatId = _getChatId(userId, motherId);
      final snapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('senderId', isEqualTo: motherId) // Messages from mother
          .where('read', isEqualTo: false)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Get monthly statistics
  Future<Map<String, dynamic>> getMonthlyStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      // Get monthly home visits
      final visitsSnapshot = await _firestore
          .collection('home_visits')
          .where('fpWorkerId', isEqualTo: userId)
          .where('visitDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .get();

      // Get monthly follow-ups completed
      final followUpsSnapshot = await _firestore
          .collection('follow_ups')
          .where('fpWorkerId', isEqualTo: userId)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .get();

      // Get monthly advice sent
      final adviceSnapshot = await _firestore
          .collection('family_planning_advice')
          .where('fpWorkerId', isEqualTo: userId)
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .get();

      return {
        'visitsThisMonth': visitsSnapshot.docs.length,
        'followUpsCompleted': followUpsSnapshot.docs.length,
        'adviceSent': adviceSnapshot.docs.length,
      };
    } catch (e) {
      print('❌ Error getting monthly stats: $e');
      return {};
    }
  }

  // Get current user ID
  String getCurrentUserId() {
    return _auth.currentUser?.uid ?? '';
  }

  // Helper method to generate consistent chat ID (kept for compatibility)
  String _generateChatId(String userId, String motherId) {
    return _getChatId(userId, motherId);
  }
}
