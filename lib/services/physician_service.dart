import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PhysicianService {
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

  // ✅ FIXED: Get messages with mother using CONSISTENT chat structure
  Stream<QuerySnapshot> getMessagesWithMother(String motherId) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for messages stream');
        return const Stream.empty();
      }

      if (motherId.isEmpty || motherId == 'null') {
        print('❌ Invalid Mother ID: $motherId');
        return const Stream.empty();
      }

      final chatId = _generateConsistentChatId(userId, motherId);

      print(
          '💬 Physician $userId fetching messages with mother: $motherId (Chat ID: $chatId)');

      return _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .orderBy('timestamp', descending: false)
          .snapshots()
          .handleError((error) {
        print('❌ Error in messages stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating messages stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get latest message with mother for preview
  Stream<QuerySnapshot> getLatestMessageWithMother(String motherId) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for latest message stream');
        return const Stream.empty();
      }

      if (motherId.isEmpty || motherId == 'null') {
        print('❌ Invalid Mother ID: $motherId');
        return const Stream.empty();
      }

      final chatId = _generateConsistentChatId(userId, motherId);

      return _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .snapshots()
          .handleError((error) {
        print('❌ Error in latest message stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating latest message stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Send message to mother using CONSISTENT format
  Future<void> sendMessageToMother(String motherId, String message) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (motherId.isEmpty || motherId == 'null')
        throw Exception('No mother assigned');
      if (message.trim().isEmpty) throw Exception('Message cannot be empty');

      final chatId = _generateConsistentChatId(userId, motherId);
      final timestamp = FieldValue.serverTimestamp();

      // Get physician details
      final physicianProfile = await getPhysicianProfile();
      final physicianName = physicianProfile['fullName'] ??
          physicianProfile['name'] ??
          'Physician';

      // Get mother details
      final motherDoc =
          await _firestore.collection('mothers').doc(motherId).get();
      final motherData = motherDoc.data() ?? {};
      final motherName =
          motherData['fullName'] ?? motherData['name'] ?? 'Mother';

      // Create message document (consistent with MotherService format)
      final messageData = {
        'id': _firestore.collection('messages').doc().id,
        'chatId': chatId,
        'senderId': userId,
        'senderName': physicianName,
        'senderRole': 'physician',
        'receiverId': motherId,
        'receiverRole': 'mother',
        'text': message.trim(),
        'timestamp': timestamp,
        'type': 'text',
        'read': false,
        'readBy': [],
      };

      // Add message to messages collection
      await _firestore.collection('messages').add(messageData);

      // Update or create chat document (consistent with MotherService format)
      await _firestore.collection('chats').doc(chatId).set({
        'id': chatId,
        'participants': [userId, motherId],
        'participantNames': {
          userId: physicianName,
          motherId: motherName,
        },
        'participantRoles': {
          userId: 'physician',
          motherId: 'mother',
        },
        'lastMessage': message.trim(),
        'lastMessageTime': timestamp,
        'lastMessageSender': physicianName,
        'lastMessageSenderRole': 'physician',
        'motherId': motherId,
        'staffId': userId,
        'staffType': 'physician',
        'chatType': 'mother_physician',
        'isActive': true,
        'hasUnreadMessages': true,
        'updatedAt': timestamp,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('✅ Physician sent message to mother: $motherId');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Mark all messages as read for a chat
  Future<void> markAllMessagesAsRead(String motherId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      if (motherId.isEmpty || motherId == 'null') {
        print('❌ Invalid Mother ID: $motherId');
        return;
      }

      final chatId = _generateConsistentChatId(userId, motherId);

      // Get all unread messages from mother
      final unreadMessages = await _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .where('senderId', isEqualTo: motherId)
          .where('read', isEqualTo: false)
          .get();

      // Batch update to mark as read
      final batch = _firestore.batch();
      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {
          'read': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }

      if (unreadMessages.docs.isNotEmpty) {
        await batch.commit();
        print(
            '✅ ${unreadMessages.docs.length} messages marked as read for chat: $chatId');
      }

      // Update chat to indicate no unread messages
      await _firestore.collection('chats').doc(chatId).update({
        'hasUnreadMessages': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ Error marking all messages as read: $e');
    }
  }

  // ✅ FIXED: Get assigned mothers with chat information
  Stream<QuerySnapshot> getAssignedMothersWithChats() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for assigned mothers stream');
        return const Stream.empty();
      }

      print('👨‍⚕️ Physician $userId fetching assigned mothers with chat info');

      return _firestore
          .collection('mothers')
          .where('assignedPhysician', isEqualTo: userId)
          .snapshots()
          .handleError((error) {
        print('❌ Error in assigned mothers stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating assigned mothers stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get physician's profile
  Future<Map<String, dynamic>> getPhysicianProfile() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for physician profile');
        return {};
      }

      final doc = await _firestore.collection('physicians').doc(userId).get();
      if (!doc.exists) {
        print('❌ Physician document not found: $userId');
        return {};
      }

      final data = doc.data() ?? {};
      print('✅ Physician profile loaded: ${data['fullName'] ?? data['name']}');
      return data;
    } catch (e) {
      print('❌ Error getting physician profile: $e');
      return {};
    }
  }

  // ✅ FIXED: Stream physician profile updates
  Stream<DocumentSnapshot> getPhysicianProfileStream() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for physician profile stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('physicians')
          .doc(userId)
          .snapshots()
          .handleError((error) {
        print('❌ Error in physician profile stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating physician profile stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get assigned mothers (patients)
  Stream<QuerySnapshot> getAssignedMothers() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for assigned mothers stream');
        return const Stream.empty();
      }

      print('👨‍⚕️ Physician $userId fetching assigned mothers');

      return _firestore
          .collection('mothers')
          .where('assignedPhysician', isEqualTo: userId)
          .snapshots()
          .handleError((error) {
        print('❌ Error in assigned mothers stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating assigned mothers stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get appointments for physician
  Stream<QuerySnapshot> getAppointments() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for appointments stream');
        return const Stream.empty();
      }

      print('📅 Physician $userId fetching appointments');

      return _firestore
          .collection('appointments')
          .where('physicianId', isEqualTo: userId)
          .orderBy('appointmentDate', descending: false)
          .snapshots()
          .handleError((error) {
        print('❌ Error in appointments stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating appointments stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get appointments for today
  Future<List<Map<String, dynamic>>> getTodayAppointments() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      print('📅 Physician $userId fetching today\'s appointments');

      final snapshot = await _firestore
          .collection('appointments')
          .where('physicianId', isEqualTo: userId)
          .where('appointmentDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('appointmentDate',
              isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .where('status', whereIn: ['scheduled', 'confirmed', 'pending'])
          .orderBy('appointmentDate', descending: false)
          .get();

      final appointments = snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = data['appointmentDate'];
        return {
          'id': doc.id,
          ...data,
          'appointmentDate':
              timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
          'motherId': _safeString(data['motherId']),
          'appointmentType': _safeString(data['appointmentType'], 'Checkup'),
        };
      }).toList();

      print('✅ Found ${appointments.length} appointments today');
      return appointments;
    } catch (e) {
      print('❌ Error getting today appointments: $e');
      return [];
    }
  }

  // ✅ FIXED: Approve/reschedule appointment
  Future<void> updateAppointmentStatus(
      String appointmentId, String status) async {
    try {
      if (appointmentId.isEmpty) throw Exception('Appointment ID is required');

      await _firestore.collection('appointments').doc(appointmentId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment $appointmentId updated to: $status');
    } catch (e) {
      print('❌ Error updating appointment status: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get symptom reports for a specific mother
  Stream<QuerySnapshot> getMotherSymptomReports(String motherId) {
    try {
      if (motherId.isEmpty) {
        print('❌ Invalid Mother ID for symptom reports');
        return const Stream.empty();
      }

      print('🩺 Physician fetching symptoms for mother: $motherId');

      return _firestore
          .collection('symptom_reports')
          .where('motherId', isEqualTo: motherId)
          .orderBy('reportedAt', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in symptom reports stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating symptom reports stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get ALL symptom reports from assigned mothers
  Stream<QuerySnapshot> getAllAssignedMothersSymptoms() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for symptoms stream');
        return const Stream.empty();
      }

      print('🩺 Physician $userId fetching ALL symptoms from assigned mothers');

      return _firestore
          .collection('symptom_reports')
          .where('physicianId', isEqualTo: userId)
          .orderBy('reportedAt', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in symptoms stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating symptoms stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get urgent symptom reports (high severity, not reviewed)
  Stream<QuerySnapshot> getUrgentSymptoms() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for urgent symptoms stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('symptom_reports')
          .where('physicianId', isEqualTo: userId)
          .where('severity', isEqualTo: 'high')
          .where('reviewed', isEqualTo: false)
          .orderBy('reportedAt', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in urgent symptoms stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating urgent symptoms stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Add clinical note to a report
  Future<void> addClinicalNote(String reportId, String note) async {
    try {
      if (reportId.isEmpty) throw Exception('Report ID is required');
      if (note.trim().isEmpty) throw Exception('Clinical note cannot be empty');

      await _firestore.collection('symptom_reports').doc(reportId).update({
        'clinicalNote': note.trim(),
        'reviewed': true,
        'reviewedAt': FieldValue.serverTimestamp(),
        'status': 'reviewed',
      });
      print('✅ Clinical note added to report: $reportId');
    } catch (e) {
      print('❌ Error adding clinical note: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Mark symptom as reviewed
  Future<void> markSymptomAsReviewed(String reportId) async {
    try {
      if (reportId.isEmpty) throw Exception('Report ID is required');

      await _firestore.collection('symptom_reports').doc(reportId).update({
        'reviewed': true,
        'reviewedAt': FieldValue.serverTimestamp(),
        'status': 'reviewed',
      });
      print('✅ Symptom report marked as reviewed: $reportId');
    } catch (e) {
      print('❌ Error marking symptom as reviewed: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Create health report
  Future<void> createHealthReport({
    required String motherId,
    required String reportType,
    required String findings,
    required String recommendations,
    String? diagnosis,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (motherId.isEmpty) throw Exception('Mother ID is required');
      if (findings.trim().isEmpty) throw Exception('Findings cannot be empty');
      if (recommendations.trim().isEmpty)
        throw Exception('Recommendations cannot be empty');

      await _firestore.collection('health_reports').add({
        'motherId': motherId,
        'physicianId': userId,
        'reportType': reportType,
        'findings': findings.trim(),
        'recommendations': recommendations.trim(),
        'diagnosis': diagnosis?.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'completed',
      });
      print('✅ Health report created for mother: $motherId');
    } catch (e) {
      print('❌ Error creating health report: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get health reports created by physician
  Stream<QuerySnapshot> getHealthReports([String? motherId]) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for health reports stream');
        return const Stream.empty();
      }

      Query query = _firestore
          .collection('health_reports')
          .where('physicianId', isEqualTo: userId)
          .orderBy('createdAt', descending: true);

      if (motherId != null && motherId.isNotEmpty) {
        query = query.where('motherId', isEqualTo: motherId);
      }

      return query.snapshots().handleError((error) {
        print('❌ Error in health reports stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating health reports stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get conversation with mother (compatibility method)
  Stream<QuerySnapshot> getConversationWithMother(String motherId) {
    return getMessagesWithMother(motherId);
  }

  // ✅ FIXED: Get all chats with mothers using consistent structure
  Stream<QuerySnapshot> getAllChats() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for chats stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('chats')
          .where('staffId', isEqualTo: userId)
          .where('staffType', isEqualTo: 'physician')
          .where('isActive', isEqualTo: true)
          .orderBy('lastMessageTime', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in chats stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating chats stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get dashboard stats
  Future<Map<String, dynamic>> getDashboardStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      print('📊 Physician $userId fetching dashboard stats');

      // Get assigned mothers count
      final mothersSnapshot = await _firestore
          .collection('mothers')
          .where('assignedPhysician', isEqualTo: userId)
          .get();
      final assignedMothersCount = mothersSnapshot.docs.length;

      // Get today's appointments count
      final todayAppointments = await getTodayAppointments();
      final appointmentsTodayCount = todayAppointments.length;

      // Get pending reports count (symptoms not reviewed)
      final pendingReportsSnapshot = await _firestore
          .collection('symptom_reports')
          .where('physicianId', isEqualTo: userId)
          .where('reviewed', isEqualTo: false)
          .get();
      final pendingReportsCount = pendingReportsSnapshot.docs.length;

      // Get alerts count (symptoms with high severity not reviewed)
      final alertsSnapshot = await _firestore
          .collection('symptom_reports')
          .where('physicianId', isEqualTo: userId)
          .where('severity', isEqualTo: 'high')
          .where('reviewed', isEqualTo: false)
          .get();
      final alertsCount = alertsSnapshot.docs.length;

      // Get unread messages count using consistent structure
      final unreadMessagesCount = await getUnreadMessagesCount();

      final stats = {
        'assignedMothers': assignedMothersCount,
        'appointmentsToday': appointmentsTodayCount,
        'pendingReports': pendingReportsCount,
        'alerts': alertsCount,
        'unreadMessages': unreadMessagesCount,
      };

      print('✅ Dashboard stats: $stats');
      return stats;
    } catch (e) {
      print('❌ Error getting dashboard stats: $e');
      return {
        'assignedMothers': 0,
        'appointmentsToday': 0,
        'pendingReports': 0,
        'alerts': 0,
        'unreadMessages': 0,
      };
    }
  }

  // ✅ FIXED: Get mother full details
  Future<Map<String, dynamic>> getMotherDetails(String motherId) async {
    try {
      if (motherId.isEmpty) {
        print('❌ Invalid Mother ID');
        return {
          'id': motherId,
          'fullName': 'Unknown Mother',
          'age': 0,
          'pregnancyWeek': 0,
        };
      }

      final doc = await _firestore.collection('mothers').doc(motherId).get();
      if (!doc.exists) {
        print('❌ Mother document not found: $motherId');
        return {
          'id': motherId,
          'fullName': 'Unknown Mother',
          'age': 0,
          'pregnancyWeek': 0,
        };
      }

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

  // ✅ FIXED: Schedule appointment for mother
  Future<void> scheduleAppointment({
    required String motherId,
    required DateTime date,
    required String notes,
    required String appointmentType,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (motherId.isEmpty) throw Exception('Mother ID is required');
      if (date.isBefore(DateTime.now())) {
        throw Exception('Appointment date cannot be in the past');
      }
      if (notes.trim().isEmpty) throw Exception('Notes cannot be empty');

      await _firestore.collection('appointments').add({
        'motherId': motherId,
        'physicianId': userId,
        'appointmentDate': Timestamp.fromDate(date),
        'notes': notes.trim(),
        'appointmentType': appointmentType,
        'status': 'scheduled',
        'createdAt': FieldValue.serverTimestamp(),
        'scheduledBy': 'physician',
      });
      print('✅ Appointment scheduled for mother: $motherId on $date');
    } catch (e) {
      print('❌ Error scheduling appointment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Send treatment advice to mother
  Future<void> sendTreatmentAdvice({
    required String motherId,
    required String advice,
    required String type,
    String? diagnosis,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (motherId.isEmpty) throw Exception('Mother ID is required');
      if (advice.trim().isEmpty) throw Exception('Advice cannot be empty');

      final physicianProfile = await getPhysicianProfile();

      await _firestore.collection('treatment_advice').add({
        'motherId': motherId,
        'physicianId': userId,
        'advice': advice.trim(),
        'type': type,
        'diagnosis': diagnosis?.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'physicianName': physicianProfile['fullName'] ??
            physicianProfile['name'] ??
            'Physician',
        'status': 'active',
      });
      print('✅ Treatment advice sent to mother: $motherId');
    } catch (e) {
      print('❌ Error sending treatment advice: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get treatment advice sent by physician
  Stream<QuerySnapshot> getSentTreatmentAdvice() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for treatment advice stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('treatment_advice')
          .where('physicianId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in treatment advice stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating treatment advice stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get treatment advice for specific mother
  Stream<QuerySnapshot> getMotherTreatmentAdvice(String motherId) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for mother treatment advice stream');
        return const Stream.empty();
      }

      if (motherId.isEmpty) {
        print('❌ Invalid Mother ID for treatment advice');
        return const Stream.empty();
      }

      return _firestore
          .collection('treatment_advice')
          .where('physicianId', isEqualTo: userId)
          .where('motherId', isEqualTo: motherId)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in mother treatment advice stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating mother treatment advice stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get mother symptoms
  Stream<QuerySnapshot> getMotherSymptoms(String motherId) {
    try {
      if (motherId.isEmpty) {
        print('❌ Invalid Mother ID for symptoms');
        return const Stream.empty();
      }

      return _firestore
          .collection('symptom_reports')
          .where('motherId', isEqualTo: motherId)
          .orderBy('reportedAt', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in mother symptoms stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating mother symptoms stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get unread messages count using consistent structure
  Future<int> getUnreadMessagesCount() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return 0;

    try {
      // Get all chats where physician is staff
      final chatsSnapshot = await _firestore
          .collection('chats')
          .where('staffId', isEqualTo: userId)
          .where('staffType', isEqualTo: 'physician')
          .where('isActive', isEqualTo: true)
          .get();

      int totalUnread = 0;

      for (final chatDoc in chatsSnapshot.docs) {
        final chatId = chatDoc.id;
        final unreadMessages = await _firestore
            .collection('messages')
            .where('chatId', isEqualTo: chatId)
            .where('senderId', isNotEqualTo: userId) // Messages from mothers
            .where('read', isEqualTo: false)
            .get();

        totalUnread += unreadMessages.docs.length;
      }

      print('📨 Physician has $totalUnread unread messages');
      return totalUnread;
    } catch (e) {
      print('❌ Error getting unread messages count: $e');
      return 0;
    }
  }

  // ✅ FIXED: Mark message as read
  Future<void> markMessageAsRead(String messageId) async {
    try {
      if (messageId.isEmpty) throw Exception('Message ID is required');

      await _firestore.collection('messages').doc(messageId).update({
        'read': true,
        'readAt': FieldValue.serverTimestamp(),
      });
      print('✅ Message marked as read: $messageId');
    } catch (e) {
      print('❌ Error marking message as read: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get appointments for specific mother
  Stream<QuerySnapshot> getMotherAppointments(String motherId) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for mother appointments stream');
        return const Stream.empty();
      }

      if (motherId.isEmpty) {
        print('❌ Invalid Mother ID for appointments');
        return const Stream.empty();
      }

      return _firestore
          .collection('appointments')
          .where('physicianId', isEqualTo: userId)
          .where('motherId', isEqualTo: motherId)
          .orderBy('appointmentDate', descending: false)
          .snapshots()
          .handleError((error) {
        print('❌ Error in mother appointments stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating mother appointments stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Update appointment
  Future<void> updateAppointment(
    String appointmentId, {
    DateTime? newDate,
    String? notes,
    String? status,
    String? appointmentType,
  }) async {
    try {
      if (appointmentId.isEmpty) throw Exception('Appointment ID is required');

      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (newDate != null) {
        updateData['appointmentDate'] = Timestamp.fromDate(newDate);
      }
      if (notes != null) updateData['notes'] = notes.trim();
      if (status != null) updateData['status'] = status;
      if (appointmentType != null)
        updateData['appointmentType'] = appointmentType;

      await _firestore
          .collection('appointments')
          .doc(appointmentId)
          .update(updateData);
      print('✅ Appointment updated: $appointmentId');
    } catch (e) {
      print('❌ Error updating appointment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Cancel appointment
  Future<void> cancelAppointment(String appointmentId, String reason) async {
    try {
      if (appointmentId.isEmpty) throw Exception('Appointment ID is required');
      if (reason.trim().isEmpty)
        throw Exception('Cancellation reason cannot be empty');

      await _firestore.collection('appointments').doc(appointmentId).update({
        'status': 'cancelled',
        'cancellationReason': reason.trim(),
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment cancelled: $appointmentId');
    } catch (e) {
      print('❌ Error cancelling appointment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get mother's upcoming appointments
  Future<List<Map<String, dynamic>>> getMotherUpcomingAppointments(
      String motherId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    try {
      final now = Timestamp.now();

      final snapshot = await _firestore
          .collection('appointments')
          .where('physicianId', isEqualTo: userId)
          .where('motherId', isEqualTo: motherId)
          .where('appointmentDate', isGreaterThanOrEqualTo: now)
          .where('status', whereIn: ['scheduled', 'confirmed'])
          .orderBy('appointmentDate', descending: false)
          .get();

      final appointments = snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = data['appointmentDate'];
        return {
          'id': doc.id,
          ...data,
          'appointmentDate':
              timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
          'motherId': _safeString(data['motherId']),
          'appointmentType': _safeString(data['appointmentType'], 'Checkup'),
          'status': _safeString(data['status'], 'scheduled'),
        };
      }).toList();

      print(
          '✅ Found ${appointments.length} upcoming appointments for mother: $motherId');
      return appointments;
    } catch (e) {
      print('❌ Error getting mother upcoming appointments: $e');
      return [];
    }
  }

  // ✅ FIXED: Get mother's recent symptoms for quick view
  Future<List<Map<String, dynamic>>> getMotherRecentSymptoms(
      String motherId) async {
    try {
      if (motherId.isEmpty) return [];

      final snapshot = await _firestore
          .collection('symptom_reports')
          .where('motherId', isEqualTo: motherId)
          .orderBy('reportedAt', descending: true)
          .limit(5)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        final timestamp = data['reportedAt'];
        return {
          'id': doc.id,
          ...data,
          'reportedAt':
              timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
          'symptoms': data['symptoms'] is List
              ? List<String>.from(data['symptoms'] as List)
              : [],
          'severity': _safeString(data['severity'], 'unknown'),
          'description': _safeString(data['description']),
          'reviewed': _safeBool(data['reviewed'], false),
        };
      }).toList();
    } catch (e) {
      print('❌ Error getting mother recent symptoms: $e');
      return [];
    }
  }

  // ✅ FIXED: Get all mothers with their recent activity
  Future<List<Map<String, dynamic>>> getMothersWithActivity() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    try {
      final mothersSnapshot = await _firestore
          .collection('mothers')
          .where('assignedPhysician', isEqualTo: userId)
          .get();

      final List<Map<String, dynamic>> mothersWithActivity = [];

      for (final motherDoc in mothersSnapshot.docs) {
        final motherId = motherDoc.id;
        final motherData = motherDoc.data();

        // Get recent symptoms count (last 7 days)
        final symptomsSnapshot = await _firestore
            .collection('symptom_reports')
            .where('motherId', isEqualTo: motherId)
            .where('reportedAt',
                isGreaterThanOrEqualTo: Timestamp.fromDate(
                    DateTime.now().subtract(const Duration(days: 7))))
            .get();

        // Get upcoming appointments
        final appointments = await getMotherUpcomingAppointments(motherId);

        // Get latest message using consistent structure
        final chatId = _generateConsistentChatId(userId, motherId);
        final latestMessageSnapshot = await _firestore
            .collection('messages')
            .where('chatId', isEqualTo: chatId)
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();

        String? lastMessage;
        if (latestMessageSnapshot.docs.isNotEmpty) {
          lastMessage =
              _safeString(latestMessageSnapshot.docs.first.data()['text']);
        }

        mothersWithActivity.add({
          ...motherData,
          'id': motherId,
          'fullName': _safeString(motherData['fullName'], 'Unknown Mother'),
          'age': _safeInt(motherData['age']),
          'pregnancyWeek': _safeInt(motherData['pregnancyWeek']),
          'recentSymptomsCount': symptomsSnapshot.docs.length,
          'upcomingAppointments': appointments.length,
          'lastActivity': symptomsSnapshot.docs.isNotEmpty
              ? (symptomsSnapshot.docs.first.data()['reportedAt'] as Timestamp?)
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

  // ✅ FIXED: Check if there are unread messages from a specific mother
  Future<bool> _hasUnreadMessages(String motherId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return false;

    try {
      final chatId = _generateConsistentChatId(userId, motherId);
      final snapshot = await _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .where('senderId', isEqualTo: motherId) // Messages from mother
          .where('read', isEqualTo: false)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // ✅ FIXED: Update physician profile
  Future<void> updateProfile(Map<String, dynamic> updates) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (updates.isEmpty) throw Exception('No updates provided');

      await _firestore.collection('physicians').doc(userId).update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Physician profile updated successfully');
    } catch (e) {
      print('❌ Error updating physician profile: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get physician's monthly statistics
  Future<Map<String, dynamic>> getMonthlyStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      // Get monthly appointments
      final appointmentsSnapshot = await _firestore
          .collection('appointments')
          .where('physicianId', isEqualTo: userId)
          .where('appointmentDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .get();

      // Get monthly symptom reports reviewed
      final symptomsSnapshot = await _firestore
          .collection('symptom_reports')
          .where('physicianId', isEqualTo: userId)
          .where('reviewedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .get();

      // Get monthly health reports
      final healthReportsSnapshot = await _firestore
          .collection('health_reports')
          .where('physicianId', isEqualTo: userId)
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .get();

      return {
        'appointmentsThisMonth': appointmentsSnapshot.docs.length,
        'symptomsReviewed': symptomsSnapshot.docs.length,
        'healthReportsCreated': healthReportsSnapshot.docs.length,
      };
    } catch (e) {
      print('❌ Error getting monthly stats: $e');
      return {};
    }
  }

  // ✅ FIXED: Consistent chat ID generation (same as MotherService and ChatService)
  String _generateConsistentChatId(String user1, String user2) {
    final sortedIds = [user1, user2]..sort();
    return 'chat_${sortedIds[0]}_${sortedIds[1]}';
  }

  // ✅ NEW: Get current user ID
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // ✅ NEW: Initialize physician chats with assigned mothers
  Future<void> initializePhysicianChats() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final assignedMothers = await _firestore
          .collection('mothers')
          .where('assignedPhysician', isEqualTo: userId)
          .get();

      bool initializedAny = false;

      for (final motherDoc in assignedMothers.docs) {
        final motherId = motherDoc.id;
        try {
          await getOrCreateChat(motherId);
          initializedAny = true;
          print('✅ Physician chat initialized with mother: $motherId');
        } catch (e) {
          print('⚠️ Error initializing chat with mother $motherId: $e');
        }
      }

      if (initializedAny) {
        print('✅ All physician chats initialized successfully');
      } else {
        print('ℹ️ No assigned mothers to initialize chats');
      }
    } catch (e) {
      print('❌ Error initializing physician chats: $e');
    }
  }

  // ✅ NEW: Get or create chat with mother
  Future<String> getOrCreateChat(String motherId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (motherId.isEmpty || motherId == 'null')
        throw Exception('Invalid mother ID');

      final chatId = _generateConsistentChatId(userId, motherId);
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      if (!chatDoc.exists) {
        // Get physician details
        final physicianProfile = await getPhysicianProfile();
        final physicianName = physicianProfile['fullName'] ??
            physicianProfile['name'] ??
            'Physician';

        // Get mother details
        final motherDoc =
            await _firestore.collection('mothers').doc(motherId).get();
        final motherData = motherDoc.data() ?? {};
        final motherName =
            motherData['fullName'] ?? motherData['name'] ?? 'Mother';

        // Create chat document
        await _firestore.collection('chats').doc(chatId).set({
          'id': chatId,
          'participants': [userId, motherId],
          'participantNames': {
            userId: physicianName,
            motherId: motherName,
          },
          'participantRoles': {
            userId: 'physician',
            motherId: 'mother',
          },
          'lastMessage': 'Chat started',
          'lastMessageTime': FieldValue.serverTimestamp(),
          'motherId': motherId,
          'staffId': userId,
          'staffType': 'physician',
          'chatType': 'mother_physician',
          'isActive': true,
          'hasUnreadMessages': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        print('✅ New physician chat created: $chatId');
      }

      return chatId;
    } catch (e) {
      print('❌ Error getting or creating physician chat: $e');
      rethrow;
    }
  }
}
