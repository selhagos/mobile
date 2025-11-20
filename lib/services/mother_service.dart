import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MotherService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ✅ FIXED: Get assigned staff (physician and FP worker) with real-time updates
  Stream<Map<String, dynamic>> getMotherAssignedStaff() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for assigned staff stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('mothers')
          .doc(userId)
          .snapshots()
          .asyncMap((snapshot) async {
        if (!snapshot.exists) {
          print('❌ Mother document not found: $userId');
          return {};
        }

        final data = snapshot.data() ?? {};
        final physicianId = data['assignedPhysician']?.toString();
        final fpWorkerId = data['assignedFPWorker']?.toString();

        Map<String, dynamic> result = {
          'physicianId': physicianId,
          'fpWorkerId': fpWorkerId,
          'hasPhysician': physicianId != null &&
              physicianId.isNotEmpty &&
              physicianId != 'null',
          'hasFPWorker': fpWorkerId != null &&
              fpWorkerId.isNotEmpty &&
              fpWorkerId != 'null',
        };

        // Get physician details if assigned
        if (result['hasPhysician'] == true) {
          try {
            final physicianDoc = await _firestore
                .collection('physicians')
                .doc(physicianId)
                .get();
            if (physicianDoc.exists) {
              result['physician'] = {
                'id': physicianId,
                ...?physicianDoc.data(),
              };
              print(
                  '✅ Physician assigned: ${physicianDoc.data()?['fullName'] ?? physicianDoc.data()?['name']}');
            } else {
              print('⚠️ Physician document not found: $physicianId');
              result['hasPhysician'] = false;
            }
          } catch (e) {
            print('⚠️ Error fetching physician details: $e');
            result['hasPhysician'] = false;
          }
        }

        // Get FP worker details if assigned
        if (result['hasFPWorker'] == true) {
          try {
            final fpWorkerDoc =
                await _firestore.collection('fpworkers').doc(fpWorkerId).get();
            if (fpWorkerDoc.exists) {
              result['fpworker'] = {
                'id': fpWorkerId,
                ...?fpWorkerDoc.data(),
              };
              print(
                  '✅ FP Worker assigned: ${fpWorkerDoc.data()?['fullName'] ?? fpWorkerDoc.data()?['name']}');
            } else {
              print('⚠️ FP Worker document not found: $fpWorkerId');
              result['hasFPWorker'] = false;
            }
          } catch (e) {
            print('⚠️ Error fetching FP worker details: $e');
            result['hasFPWorker'] = false;
          }
        }

        return result;
      });
    } catch (e) {
      print('❌ Error creating assigned staff stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get staff details (physician or FP worker)
  Future<Map<String, dynamic>> getStaffDetails(
      String staffId, String staffType) async {
    try {
      if (staffId.isEmpty || staffId == 'null') {
        print('❌ Invalid Staff ID: $staffId');
        return {'error': 'No staff assigned', 'hasStaff': false};
      }

      final collection =
          staffType.toLowerCase() == 'physician' ? 'physicians' : 'fpworkers';
      final doc = await _firestore.collection(collection).doc(staffId).get();

      if (!doc.exists) {
        print('❌ $staffType document not found: $staffId');
        return {'error': '$staffType not found', 'hasStaff': false};
      }

      final data = doc.data() ?? {};
      print('✅ $staffType details loaded: ${data['fullName'] ?? data['name']}');
      return {
        ...data,
        'id': staffId,
        'hasStaff': true,
      };
    } catch (e) {
      print('❌ Error getting staff details: $e');
      return {'error': 'Failed to load details', 'hasStaff': false};
    }
  }

  // ✅ FIXED: Get messages with staff member
  Stream<QuerySnapshot> getMessagesWithStaff(String staffId, String staffType) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for messages stream');
        return const Stream.empty();
      }

      if (staffId.isEmpty || staffId == 'null') {
        print('❌ Invalid Staff ID: $staffId');
        return const Stream.empty();
      }

      final chatId = _generateConsistentChatId(userId, staffId);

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

  // ✅ FIXED: Get latest message with staff member for preview
  Stream<QuerySnapshot> getLatestMessageWithStaff(String staffId) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for latest message stream');
        return const Stream.empty();
      }

      if (staffId.isEmpty || staffId == 'null') {
        print('❌ Staff ID is empty');
        return const Stream.empty();
      }

      final chatId = _generateConsistentChatId(userId, staffId);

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

  // ✅ FIXED: Send message to staff (works for both physician and FP worker)
  Future<void> sendMessageToStaff({
    required String staffId,
    required String staffType,
    required String message,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (staffId.isEmpty || staffId == 'null')
        throw Exception('No staff assigned');
      if (message.trim().isEmpty) throw Exception('Message cannot be empty');

      final chatId = _generateConsistentChatId(userId, staffId);
      final timestamp = FieldValue.serverTimestamp();

      // Get mother details
      final motherDoc =
          await _firestore.collection('mothers').doc(userId).get();
      final motherData = motherDoc.data() ?? {};
      final motherName =
          motherData['fullName'] ?? motherData['name'] ?? 'Mother';

      // Create message document
      final messageData = {
        'id': _firestore.collection('messages').doc().id,
        'chatId': chatId,
        'senderId': userId,
        'senderName': motherName,
        'senderRole': 'mother',
        'receiverId': staffId,
        'receiverRole': staffType.toLowerCase(),
        'text': message.trim(),
        'timestamp': timestamp,
        'type': 'text',
        'read': false,
        'readBy': [],
      };

      // Add message to messages collection
      await _firestore.collection('messages').add(messageData);

      // Update or create chat document
      await _firestore.collection('chats').doc(chatId).set({
        'id': chatId,
        'participants': [userId, staffId],
        'participantNames': {
          userId: motherName,
          staffId: 'Loading...', // Will be updated when staff sends message
        },
        'participantRoles': {
          userId: 'mother',
          staffId: staffType.toLowerCase(),
        },
        'lastMessage': message.trim(),
        'lastMessageTime': timestamp,
        'lastMessageSender': motherName,
        'lastMessageSenderRole': 'mother',
        'motherId': userId,
        'staffId': staffId,
        'staffType': staffType.toLowerCase(),
        'chatType': 'mother_${staffType.toLowerCase()}',
        'isActive': true,
        'hasUnreadMessages': true,
        'updatedAt': timestamp,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('✅ Message sent to $staffType: $staffId');
    } catch (e) {
      print('❌ Error sending message to staff: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Mark all messages as read
  Future<void> markAllMessagesAsRead(String staffId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      if (staffId.isEmpty || staffId == 'null') {
        print('❌ Staff ID is empty');
        return;
      }

      final chatId = _generateConsistentChatId(userId, staffId);

      // Get all unread messages from staff
      final unreadMessages = await _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .where('senderId', isEqualTo: staffId)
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
        print('✅ ${unreadMessages.docs.length} messages marked as read');
      }

      // Update chat to indicate no unread messages
      await _firestore.collection('chats').doc(chatId).update({
        'hasUnreadMessages': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ Error marking messages as read: $e');
    }
  }

  // ✅ FIXED: Check if mother has assigned physician
  Future<bool> hasAssignedPhysician() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final motherDoc =
          await _firestore.collection('mothers').doc(userId).get();
      if (!motherDoc.exists) return false;

      final physicianId = motherDoc.data()?['assignedPhysician']?.toString();
      final hasPhysician = physicianId != null &&
          physicianId.isNotEmpty &&
          physicianId != 'null';

      print('🔍 Physician Assignment: $hasPhysician (ID: $physicianId)');
      return hasPhysician;
    } catch (e) {
      print('❌ Error checking physician assignment: $e');
      return false;
    }
  }

  // ✅ FIXED: Check if mother has assigned FP worker
  Future<bool> hasAssignedFPWorker() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final motherDoc =
          await _firestore.collection('mothers').doc(userId).get();
      if (!motherDoc.exists) return false;

      final fpWorkerId = motherDoc.data()?['assignedFPWorker']?.toString();
      final hasFPWorker =
          fpWorkerId != null && fpWorkerId.isNotEmpty && fpWorkerId != 'null';

      print('🔍 FP Worker Assignment: $hasFPWorker (ID: $fpWorkerId)');
      return hasFPWorker;
    } catch (e) {
      print('❌ Error checking FP worker assignment: $e');
      return false;
    }
  }

  // ✅ FIXED: Get current mother's profile
  Future<Map<String, dynamic>> getMotherProfile() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found');
        return {};
      }

      final doc = await _firestore.collection('mothers').doc(userId).get();
      if (!doc.exists) {
        print('❌ Mother document not found: $userId');
        return {};
      }

      final data = doc.data() ?? {};
      print('✅ Mother profile loaded: ${data['fullName'] ?? data['name']}');
      return data;
    } catch (e) {
      print('❌ Error getting mother profile: $e');
      return {};
    }
  }

  // ✅ FIXED: Stream mother profile updates
  Stream<DocumentSnapshot> getMotherProfileStream() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for profile stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('mothers')
          .doc(userId)
          .snapshots()
          .handleError((error) {
        print('❌ Error in profile stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating profile stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get assigned physician info
  Future<Map<String, dynamic>?> getAssignedPhysician() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null;

      final motherDoc =
          await _firestore.collection('mothers').doc(userId).get();
      if (!motherDoc.exists) return null;

      final physicianId = motherDoc.data()?['assignedPhysician']?.toString();
      if (physicianId == null || physicianId.isEmpty || physicianId == 'null') {
        print('ℹ️ No physician assigned');
        return null;
      }

      final physicianDoc =
          await _firestore.collection('physicians').doc(physicianId).get();
      if (!physicianDoc.exists) {
        print('❌ Physician document not found: $physicianId');
        return null;
      }

      final data = physicianDoc.data();
      print('✅ Physician data loaded: ${data?['fullName'] ?? data?['name']}');
      return {
        'id': physicianId,
        ...?data,
      };
    } catch (e) {
      print('❌ Error getting assigned physician: $e');
      return null;
    }
  }

  // ✅ FIXED: Get assigned FP worker info
  Future<Map<String, dynamic>?> getAssignedFPWorker() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null;

      final motherDoc =
          await _firestore.collection('mothers').doc(userId).get();
      if (!motherDoc.exists) return null;

      final fpWorkerId = motherDoc.data()?['assignedFPWorker']?.toString();
      if (fpWorkerId == null || fpWorkerId.isEmpty || fpWorkerId == 'null') {
        print('ℹ️ No FP worker assigned');
        return null;
      }

      final fpWorkerDoc =
          await _firestore.collection('fpworkers').doc(fpWorkerId).get();
      if (!fpWorkerDoc.exists) {
        print('❌ FP worker document not found: $fpWorkerId');
        return null;
      }

      final data = fpWorkerDoc.data();
      print('✅ FP worker data loaded: ${data?['fullName'] ?? data?['name']}');
      return {
        'id': fpWorkerId,
        ...?data,
      };
    } catch (e) {
      print('❌ Error getting assigned FP worker: $e');
      return null;
    }
  }

  // ✅ FIXED: Get appointments for current mother
  Stream<QuerySnapshot> getAppointments() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for appointments stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('appointments')
          .where('motherId', isEqualTo: userId)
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

  // ✅ FIXED: Book appointment with validation
  Future<void> bookAppointment({
    required String physicianId,
    required DateTime appointmentDate,
    required String appointmentType,
    required String notes,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (physicianId.isEmpty) throw Exception('Physician ID is required');
      if (appointmentDate.isBefore(DateTime.now())) {
        throw Exception('Appointment date cannot be in the past');
      }

      await _firestore.collection('appointments').add({
        'motherId': userId,
        'physicianId': physicianId,
        'appointmentDate': Timestamp.fromDate(appointmentDate),
        'appointmentType': appointmentType,
        'notes': notes,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment booked successfully');
    } catch (e) {
      print('❌ Error booking appointment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Report symptoms to assigned physician with validation
  Future<void> reportSymptoms({
    required List<String> symptoms,
    required String severity,
    required String description,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (symptoms.isEmpty) throw Exception('At least one symptom is required');
      if (description.isEmpty) throw Exception('Description is required');

      bool hasPhysician = await hasAssignedPhysician();
      if (!hasPhysician) {
        throw Exception(
            'No physician assigned for symptom reporting. Please contact administrator.');
      }

      final motherProfile = await getMotherProfile();
      final physicianId = motherProfile['assignedPhysician'];

      if (physicianId == null) {
        throw Exception('Physician ID not found in profile');
      }

      print('📱 Mother $userId reporting symptoms to physician $physicianId');

      await _firestore.collection('symptom_reports').add({
        'motherId': userId,
        'physicianId': physicianId,
        'symptoms': symptoms,
        'severity': severity,
        'description': description,
        'reportedAt': FieldValue.serverTimestamp(),
        'reviewed': false,
        'status': 'pending',
        'motherName': motherProfile['fullName'] ?? 'Unknown Mother',
      });

      print('✅ Symptoms successfully reported to physician');
    } catch (e) {
      print('❌ Error reporting symptoms: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get symptom reports
  Stream<QuerySnapshot> getSymptomReports() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for symptom reports stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('symptom_reports')
          .where('motherId', isEqualTo: userId)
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

  // ✅ FIXED: Get treatment advice from physician
  Stream<QuerySnapshot> getTreatmentAdvice() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for treatment advice stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('treatment_advice')
          .where('motherId', isEqualTo: userId)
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

  // ✅ FIXED: Get family planning advice from FP worker
  Stream<QuerySnapshot> getFamilyPlanningAdvice() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for family planning advice stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('family_planning_advice')
          .where('motherId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in family planning advice stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating family planning advice stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get conversation with error handling
  Stream<QuerySnapshot> getConversation(String otherUserId) {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for conversation stream');
        return const Stream.empty();
      }

      if (otherUserId.isEmpty) {
        print('❌ Other user ID is empty');
        return const Stream.empty();
      }

      final chatId = _generateConsistentChatId(userId, otherUserId);

      return _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .orderBy('timestamp', descending: false)
          .snapshots()
          .handleError((error) {
        print('❌ Error in conversation stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating conversation stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Send message with validation
  Future<void> sendMessage({
    required String recipientId,
    required String message,
    required String recipientRole,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (recipientId.isEmpty) throw Exception('Recipient ID is required');
      if (message.isEmpty) throw Exception('Message cannot be empty');

      final motherProfile = await getMotherProfile();
      final chatId = _generateConsistentChatId(userId, recipientId);

      await _firestore.collection('messages').add({
        'chatId': chatId,
        'senderId': userId,
        'receiverId': recipientId,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'senderRole': 'mother',
        'receiverRole': recipientRole,
        'motherName': motherProfile['fullName'] ?? 'Unknown Mother',
      });

      print('✅ Message sent to $recipientRole');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get emergency contacts
  Future<Map<String, dynamic>> getEmergencyContacts() async {
    try {
      final physician = await getAssignedPhysician();
      final fpWorker = await getAssignedFPWorker();

      return {
        'physician': physician,
        'fpWorker': fpWorker,
      };
    } catch (e) {
      print('❌ Error getting emergency contacts: $e');
      return {
        'physician': null,
        'fpWorker': null,
      };
    }
  }

  // ✅ FIXED: Report emergency with validation
  Future<void> reportEmergency(String description) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (description.isEmpty)
        throw Exception('Emergency description is required');

      final motherProfile = await getMotherProfile();
      final physicianId = motherProfile['assignedPhysician'];
      final fpWorkerId = motherProfile['assignedFPWorker'];

      final emergencyData = {
        'motherId': userId,
        'physicianId': physicianId,
        'fpWorkerId': fpWorkerId,
        'message': description,
        'severity': 'critical',
        'createdAt': FieldValue.serverTimestamp(),
        'isResolved': false,
        'type': 'emergency',
        'motherName': motherProfile['fullName'] ?? 'Unknown Mother',
        'status': 'pending',
      };

      await _firestore.collection('emergency_alerts').add(emergencyData);

      print('🚨 Emergency reported successfully');
    } catch (e) {
      print('❌ Error reporting emergency: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get latest message for chat preview
  Stream<QuerySnapshot> getLatestMessage() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for latest message stream');
        return const Stream.empty();
      }

      return Stream.fromFuture(getMotherProfile()).asyncExpand((motherProfile) {
        final physicianId = motherProfile['assignedPhysician'];
        if (physicianId == null) {
          print('ℹ️ No physician assigned for latest message');
          return const Stream.empty();
        }

        final chatId = _generateConsistentChatId(userId, physicianId);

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
      });
    } catch (e) {
      print('❌ Error creating latest message stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get dashboard stats with comprehensive error handling
  Future<Map<String, dynamic>> getDashboardStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      print('❌ No user ID found for dashboard stats');
      return {};
    }

    try {
      // Get appointments count
      final appointmentsSnapshot = await _firestore
          .collection('appointments')
          .where('motherId', isEqualTo: userId)
          .get();
      final appointmentsCount = appointmentsSnapshot.docs.length;

      // Get symptom reports count
      final symptomsSnapshot = await _firestore
          .collection('symptom_reports')
          .where('motherId', isEqualTo: userId)
          .get();
      final symptomsCount = symptomsSnapshot.docs.length;

      // Get unread messages count
      final physician = await getAssignedPhysician();
      int unreadMessagesCount = 0;
      if (physician != null) {
        final physicianId = physician['uid'] ?? physician['id'];
        if (physicianId != null) {
          unreadMessagesCount =
              await getUnreadMessagesCount(physicianId.toString());
        }
      }

      // Get pending advice count
      final medicalAdviceSnapshot = await _firestore
          .collection('treatment_advice')
          .where('motherId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .get();

      final fpAdviceSnapshot = await _firestore
          .collection('family_planning_advice')
          .where('motherId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .get();

      final pendingAdviceCount =
          medicalAdviceSnapshot.docs.length + fpAdviceSnapshot.docs.length;

      return {
        'appointments': appointmentsCount,
        'symptoms': symptomsCount,
        'unreadMessages': unreadMessagesCount,
        'pendingAdvice': pendingAdviceCount,
      };
    } catch (e) {
      print('❌ Error getting dashboard stats: $e');
      return {
        'appointments': 0,
        'symptoms': 0,
        'unreadMessages': 0,
        'pendingAdvice': 0,
      };
    }
  }

  // ✅ FIXED: Mark message as read with validation
  Future<void> markMessageAsRead(String messageId) async {
    try {
      if (messageId.isEmpty) throw Exception('Message ID is required');

      await _firestore.collection('messages').doc(messageId).update({
        'read': true,
        'readAt': FieldValue.serverTimestamp(),
      });
      print('✅ Message marked as read');
    } catch (e) {
      print('❌ Error marking message as read: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Mark advice as read with validation
  Future<void> markAdviceAsRead(String adviceId, String adviceType) async {
    try {
      if (adviceId.isEmpty) throw Exception('Advice ID is required');

      final collection = adviceType == 'family_planning'
          ? 'family_planning_advice'
          : 'treatment_advice';

      await _firestore.collection(collection).doc(adviceId).update({
        'read': true,
        'readAt': FieldValue.serverTimestamp(),
      });
      print('✅ $adviceType advice marked as read');
    } catch (e) {
      print('❌ Error marking advice as read: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get upcoming appointments with error handling
  Future<List<Map<String, dynamic>>> getUpcomingAppointments() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      print('❌ No user ID found for upcoming appointments');
      return [];
    }

    try {
      final now = Timestamp.now();
      final snapshot = await _firestore
          .collection('appointments')
          .where('motherId', isEqualTo: userId)
          .where('appointmentDate', isGreaterThanOrEqualTo: now)
          .where('status', whereIn: ['scheduled', 'pending', 'confirmed'])
          .orderBy('appointmentDate', descending: false)
          .limit(5)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
          'appointmentDate': (data['appointmentDate'] as Timestamp).toDate(),
        };
      }).toList();
    } catch (e) {
      print('❌ Error getting upcoming appointments: $e');
      return [];
    }
  }

  // ✅ FIXED: Get unread messages count for specific staff
  Future<int> getUnreadMessagesCount(String staffId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return 0;

      if (staffId.isEmpty || staffId == 'null') return 0;

      final chatId = _generateConsistentChatId(userId, staffId);

      final snapshot = await _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .where('senderId', isEqualTo: staffId)
          .where('read', isEqualTo: false)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      print('❌ Error getting unread messages count: $e');
      return 0;
    }
  }

  // ✅ FIXED: Get physician details for display
  Future<Map<String, dynamic>> getPhysicianDetails() async {
    try {
      final physician = await getAssignedPhysician();
      if (physician == null) {
        return {
          'name': 'No Physician Assigned',
          'specialization': 'Please contact administrator',
          'phone': 'N/A',
          'email': 'N/A',
          'id': null,
          'hasPhysician': false,
        };
      }

      return {
        'name':
            physician['fullName'] ?? physician['name'] ?? 'Unknown Physician',
        'specialization': physician['specialization'] ?? 'General Physician',
        'phone': physician['phone'] ?? 'N/A',
        'email': physician['email'] ?? 'N/A',
        'id': physician['uid'] ?? physician['id'],
        'hasPhysician': true,
      };
    } catch (e) {
      print('❌ Error getting physician details: $e');
      return {
        'name': 'Error Loading',
        'specialization': 'Error',
        'phone': 'N/A',
        'email': 'N/A',
        'id': null,
        'hasPhysician': false,
      };
    }
  }

  // ✅ FIXED: Get FP worker details for display
  Future<Map<String, dynamic>> getFPWorkerDetails() async {
    try {
      final fpWorker = await getAssignedFPWorker();
      if (fpWorker == null) {
        return {
          'name': 'No FP Worker Assigned',
          'specialization': 'Please contact administrator',
          'phone': 'N/A',
          'email': 'N/A',
          'id': null,
          'hasFPWorker': false,
        };
      }

      return {
        'name': fpWorker['fullName'] ?? fpWorker['name'] ?? 'Unknown FP Worker',
        'specialization': fpWorker['specialization'] ?? 'Family Planning',
        'phone': fpWorker['phone'] ?? 'N/A',
        'email': fpWorker['email'] ?? 'N/A',
        'id': fpWorker['uid'] ?? fpWorker['id'],
        'hasFPWorker': true,
      };
    } catch (e) {
      print('❌ Error getting FP worker details: $e');
      return {
        'name': 'Error Loading',
        'specialization': 'Error',
        'phone': 'N/A',
        'email': 'N/A',
        'id': null,
        'hasFPWorker': false,
      };
    }
  }

  // ✅ FIXED: Cancel appointment with validation
  Future<void> cancelAppointment(String appointmentId) async {
    try {
      if (appointmentId.isEmpty) throw Exception('Appointment ID is required');

      await _firestore.collection('appointments').doc(appointmentId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': 'mother',
      });
      print('✅ Appointment cancelled successfully');
    } catch (e) {
      print('❌ Error cancelling appointment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Reschedule appointment with validation
  Future<void> rescheduleAppointment({
    required String appointmentId,
    required DateTime newDate,
  }) async {
    try {
      if (appointmentId.isEmpty) throw Exception('Appointment ID is required');
      if (newDate.isBefore(DateTime.now())) {
        throw Exception('New appointment date cannot be in the past');
      }

      await _firestore.collection('appointments').doc(appointmentId).update({
        'appointmentDate': Timestamp.fromDate(newDate),
        'status': 'rescheduled',
        'rescheduledAt': FieldValue.serverTimestamp(),
        'previousDate': FieldValue.serverTimestamp(),
      });
      print('✅ Appointment rescheduled successfully');
    } catch (e) {
      print('❌ Error rescheduling appointment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get all chat participants
  Future<List<Map<String, dynamic>>> getChatParticipants() async {
    try {
      final physician = await getAssignedPhysician();
      final fpWorker = await getAssignedFPWorker();

      List<Map<String, dynamic>> participants = [];

      if (physician != null) {
        final physicianId = physician['uid'] ?? physician['id'];
        if (physicianId != null) {
          participants.add({
            'id': physicianId.toString(),
            'name': physician['fullName'] ?? physician['name'] ?? 'Physician',
            'role': 'physician',
            'specialization':
                physician['specialization'] ?? 'General Physician',
            'email': physician['email'] ?? '',
            'phone': physician['phone'] ?? '',
            'hasAssignment': true,
          });
        }
      } else {
        participants.add({
          'id': 'no_physician',
          'name': 'No Physician Assigned',
          'role': 'physician',
          'specialization': 'Contact Administrator',
          'email': '',
          'phone': '',
          'hasAssignment': false,
        });
      }

      if (fpWorker != null) {
        final fpWorkerId = fpWorker['uid'] ?? fpWorker['id'];
        if (fpWorkerId != null) {
          participants.add({
            'id': fpWorkerId.toString(),
            'name': fpWorker['fullName'] ?? fpWorker['name'] ?? 'FP Worker',
            'role': 'fpworker',
            'specialization': fpWorker['specialization'] ?? 'Family Planning',
            'email': fpWorker['email'] ?? '',
            'phone': fpWorker['phone'] ?? '',
            'hasAssignment': true,
          });
        }
      } else {
        participants.add({
          'id': 'no_fpworker',
          'name': 'No FP Worker Assigned',
          'role': 'fpworker',
          'specialization': 'Contact Administrator',
          'email': '',
          'phone': '',
          'hasAssignment': false,
        });
      }

      return participants;
    } catch (e) {
      print('❌ Error getting chat participants: $e');
      return [];
    }
  }

  // ✅ FIXED: Update mother profile with validation
  Future<void> updateProfile(Map<String, dynamic> updates) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (updates.isEmpty) throw Exception('No updates provided');

      await _firestore.collection('mothers').doc(userId).update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Profile updated successfully');
    } catch (e) {
      print('❌ Error updating profile: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get medical history
  Stream<QuerySnapshot> getMedicalHistory() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for medical history stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('medical_history')
          .where('motherId', isEqualTo: userId)
          .orderBy('date', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in medical history stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating medical history stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Add medical history entry
  Future<void> addMedicalHistory({
    required String condition,
    required String description,
    required DateTime date,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (condition.isEmpty) throw Exception('Condition is required');
      if (description.isEmpty) throw Exception('Description is required');

      await _firestore.collection('medical_history').add({
        'motherId': userId,
        'condition': condition,
        'description': description,
        'date': Timestamp.fromDate(date),
        'createdAt': FieldValue.serverTimestamp(),
      });
      print('✅ Medical history added successfully');
    } catch (e) {
      print('❌ Error adding medical history: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get home visits by FP worker
  Stream<QuerySnapshot> getHomeVisits() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for home visits stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('home_visits')
          .where('motherId', isEqualTo: userId)
          .orderBy('visitDate', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in home visits stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating home visits stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get follow-ups scheduled by FP worker
  Stream<QuerySnapshot> getFollowUps() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for follow-ups stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('follow_ups')
          .where('motherId', isEqualTo: userId)
          .orderBy('followUpDate', descending: false)
          .snapshots()
          .handleError((error) {
        print('❌ Error in follow-ups stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating follow-ups stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Get pregnancy progress
  Future<Map<String, dynamic>> getPregnancyProgress() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for pregnancy progress');
        return {};
      }

      final profile = await getMotherProfile();
      final pregnancyWeek = profile['pregnancyWeek'] ?? 0;
      final dueDate = profile['dueDate'];

      return {
        'pregnancyWeek': pregnancyWeek,
        'dueDate': dueDate != null ? (dueDate as Timestamp).toDate() : null,
        'trimester': _calculateTrimester(pregnancyWeek),
        'progressPercentage': _calculateProgressPercentage(pregnancyWeek),
      };
    } catch (e) {
      print('❌ Error getting pregnancy progress: $e');
      return {
        'pregnancyWeek': 0,
        'dueDate': null,
        'trimester': 'First',
        'progressPercentage': 0.0,
      };
    }
  }

  // ✅ FIXED: Get vital signs history
  Stream<QuerySnapshot> getVitalSignsHistory() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for vital signs stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('vital_signs')
          .where('motherId', isEqualTo: userId)
          .orderBy('recordedAt', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in vital signs stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating vital signs stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Record vital signs with validation
  Future<void> recordVitalSigns({
    required double bloodPressureSystolic,
    required double bloodPressureDiastolic,
    required double heartRate,
    required double temperature,
    required double weight,
    required String notes,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Validate vital signs ranges
      if (bloodPressureSystolic <= 0 || bloodPressureSystolic > 300) {
        throw Exception('Invalid systolic blood pressure value');
      }
      if (bloodPressureDiastolic <= 0 || bloodPressureDiastolic > 200) {
        throw Exception('Invalid diastolic blood pressure value');
      }
      if (heartRate <= 0 || heartRate > 300) {
        throw Exception('Invalid heart rate value');
      }
      if (temperature <= 0 || temperature > 50) {
        throw Exception('Invalid temperature value');
      }
      if (weight <= 0 || weight > 500) {
        throw Exception('Invalid weight value');
      }

      await _firestore.collection('vital_signs').add({
        'motherId': userId,
        'bloodPressureSystolic': bloodPressureSystolic,
        'bloodPressureDiastolic': bloodPressureDiastolic,
        'heartRate': heartRate,
        'temperature': temperature,
        'weight': weight,
        'notes': notes,
        'recordedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Vital signs recorded successfully');
    } catch (e) {
      print('❌ Error recording vital signs: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get notifications
  Stream<QuerySnapshot> getNotifications() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for notifications stream');
        return const Stream.empty();
      }

      return _firestore
          .collection('notifications')
          .where('motherId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .handleError((error) {
        print('❌ Error in notifications stream: $error');
        return const Stream.empty();
      });
    } catch (e) {
      print('❌ Error creating notifications stream: $e');
      return const Stream.empty();
    }
  }

  // ✅ FIXED: Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      if (notificationId.isEmpty)
        throw Exception('Notification ID is required');

      await _firestore.collection('notifications').doc(notificationId).update({
        'read': true,
        'readAt': FieldValue.serverTimestamp(),
      });
      print('✅ Notification marked as read');
    } catch (e) {
      print('❌ Error marking notification as read: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get unread notifications count
  Stream<int> getUnreadNotificationsCount() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('❌ No user ID found for unread notifications count stream');
        return Stream.value(0);
      }

      return _firestore
          .collection('notifications')
          .where('motherId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .snapshots()
          .handleError((error) {
        print('❌ Error in unread notifications count stream: $error');
        return Stream.value(0);
      }).map((snapshot) => snapshot.docs.length);
    } catch (e) {
      print('❌ Error creating unread notifications count stream: $e');
      return Stream.value(0);
    }
  }

  // ✅ FIXED: Request physician assignment from admin
  Future<void> requestPhysicianAssignment() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final motherProfile = await getMotherProfile();

      await _firestore.collection('admin_requests').add({
        'motherId': userId,
        'motherName': motherProfile['fullName'] ?? 'Unknown Mother',
        'requestType': 'physician_assignment',
        'requestedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'priority': 'high',
      });

      print('✅ Physician assignment requested from admin');
    } catch (e) {
      print('❌ Error requesting physician assignment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Request FP worker assignment from admin
  Future<void> requestFPWorkerAssignment() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final motherProfile = await getMotherProfile();

      await _firestore.collection('admin_requests').add({
        'motherId': userId,
        'motherName': motherProfile['fullName'] ?? 'Unknown Mother',
        'requestType': 'fpworker_assignment',
        'requestedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'priority': 'medium',
      });

      print('✅ FP Worker assignment requested from admin');
    } catch (e) {
      print('❌ Error requesting FP worker assignment: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Generic method to request provider assignment
  Future<void> requestProviderAssignment() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final motherProfile = await getMotherProfile();

      await _firestore.collection('admin_requests').add({
        'motherId': userId,
        'motherName': motherProfile['fullName'] ?? 'Unknown Mother',
        'requestType': 'provider_assignment',
        'requestedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'priority': 'high',
      });

      print('✅ Provider assignment requested from admin');
    } catch (e) {
      print('❌ Error requesting provider assignment: $e');
      rethrow;
    }
  }

  // ✅ NEW: Initialize chats for mother with both staff members
  Future<void> initializeMotherChats() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      final staff = await getMotherProfile();
      final physicianId = staff['assignedPhysician']?.toString();
      final fpWorkerId = staff['assignedFPWorker']?.toString();

      bool initializedAny = false;

      // Initialize physician chat if assigned
      if (physicianId != null &&
          physicianId.isNotEmpty &&
          physicianId != 'null') {
        try {
          final physicianDoc =
              await _firestore.collection('physicians').doc(physicianId).get();
          if (physicianDoc.exists) {
            await getOrCreateChat(physicianId, 'physician');
            initializedAny = true;
            print('✅ Physician chat initialized: $physicianId');
          }
        } catch (e) {
          print('⚠️ Error initializing physician chat: $e');
        }
      }

      // Initialize FP worker chat if assigned
      if (fpWorkerId != null && fpWorkerId.isNotEmpty && fpWorkerId != 'null') {
        try {
          final fpWorkerDoc =
              await _firestore.collection('fpworkers').doc(fpWorkerId).get();
          if (fpWorkerDoc.exists) {
            await getOrCreateChat(fpWorkerId, 'fpworker');
            initializedAny = true;
            print('✅ FP Worker chat initialized: $fpWorkerId');
          }
        } catch (e) {
          print('⚠️ Error initializing FP worker chat: $e');
        }
      }

      if (initializedAny) {
        print('✅ All mother chats initialized successfully');
      } else {
        print('ℹ️ No staff assigned to initialize chats');
      }
    } catch (e) {
      print('❌ Error initializing mother chats: $e');
    }
  }

  // ✅ NEW: Check if chat exists with staff member
  Future<bool> doesChatExist(String staffId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      if (staffId.isEmpty || staffId == 'null') return false;

      final chatId = _generateConsistentChatId(userId, staffId);
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      return chatDoc.exists && (chatDoc.data()?['isActive'] ?? false);
    } catch (e) {
      print('❌ Error checking chat existence: $e');
      return false;
    }
  }

  // ✅ NEW: Get or create chat with staff member
  Future<String> getOrCreateChat(String staffId, String staffType) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      if (staffId.isEmpty || staffId == 'null')
        throw Exception('Invalid staff ID');

      final chatId = _generateConsistentChatId(userId, staffId);
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      if (!chatDoc.exists) {
        // Get mother details
        final motherDoc =
            await _firestore.collection('mothers').doc(userId).get();
        final motherData = motherDoc.data() ?? {};
        final motherName =
            motherData['fullName'] ?? motherData['name'] ?? 'Mother';

        // Get staff details
        final staffCollection =
            staffType == 'physician' ? 'physicians' : 'fpworkers';
        final staffDoc =
            await _firestore.collection(staffCollection).doc(staffId).get();
        final staffData = staffDoc.data() ?? {};
        final staffName =
            staffData['fullName'] ?? staffData['name'] ?? staffType;

        // Create chat document
        await _firestore.collection('chats').doc(chatId).set({
          'id': chatId,
          'participants': [userId, staffId],
          'participantNames': {
            userId: motherName,
            staffId: staffName,
          },
          'participantRoles': {
            userId: 'mother',
            staffId: staffType,
          },
          'lastMessage': 'Chat started',
          'lastMessageTime': FieldValue.serverTimestamp(),
          'motherId': userId,
          'staffId': staffId,
          'staffType': staffType,
          'chatType': 'mother_$staffType',
          'isActive': true,
          'hasUnreadMessages': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        print('✅ New chat created: $chatId');
      }

      return chatId;
    } catch (e) {
      print('❌ Error getting or creating chat: $e');
      rethrow;
    }
  }

  // ✅ FIXED: Get current user ID
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // Helper methods
  String _calculateTrimester(int pregnancyWeek) {
    if (pregnancyWeek <= 12) return 'First';
    if (pregnancyWeek <= 27) return 'Second';
    return 'Third';
  }

  double _calculateProgressPercentage(int pregnancyWeek) {
    return (pregnancyWeek / 40 * 100).clamp(0.0, 100.0);
  }

  // ✅ FIXED: Consistent chat ID generation (same as ChatService)
  String _generateConsistentChatId(String user1, String user2) {
    final sortedIds = [user1, user2]..sort();
    return 'chat_${sortedIds[0]}_${sortedIds[1]}';
  }

  // ✅ NEW: Helper method for chat ID generation (consistent with new chat system)
  String _getChatId(String id1, String id2) {
    final ids = [id1, id2]..sort();
    return '${ids[0]}_${ids[1]}';
  }
}
