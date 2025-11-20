import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get or create chat with assigned staff - UPDATED with better error handling
  Future<String> getOrCreateChat({
    required String motherId,
    required String staffId,
    required String staffName,
    required String staffType, // 'physician' or 'fpworker'
  }) async {
    try {
      if (motherId.isEmpty || staffId.isEmpty) {
        throw Exception('Mother ID or Staff ID cannot be empty');
      }

      // Generate consistent chat ID
      final chatId = _generateChatId(motherId, staffId);

      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      if (!chatDoc.exists) {
        // Get mother data
        final motherDoc =
            await _firestore.collection('mothers').doc(motherId).get();
        if (!motherDoc.exists) {
          throw Exception('Mother document not found: $motherId');
        }
        final motherData = motherDoc.data();

        // Get staff data based on type
        String staffCollection =
            staffType == 'physician' ? 'physicians' : 'fpworkers';
        final staffDoc =
            await _firestore.collection(staffCollection).doc(staffId).get();
        if (!staffDoc.exists) {
          throw Exception('$staffType document not found: $staffId');
        }
        final staffData = staffDoc.data();

        // Create new chat
        await _firestore.collection('chats').doc(chatId).set({
          'id': chatId,
          'participants': [motherId, staffId],
          'participantNames': {
            motherId:
                motherData?['fullName'] ?? motherData?['name'] ?? 'Mother',
            staffId: staffName,
          },
          'participantRoles': {
            motherId: 'mother',
            staffId: staffType,
          },
          'chatType': 'mother_$staffType',
          'lastMessage': 'Chat started',
          'lastMessageTime': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'motherId': motherId,
          'staffId': staffId,
          'staffType': staffType,
          'isActive': true,
          'hasUnreadMessages': false,
        });

        print(
            '✅ New chat created: $chatId between $motherId and $staffId ($staffType)');
      } else {
        print('✅ Chat already exists: $chatId');

        // Ensure chat is active
        if (!(chatDoc.data()?['isActive'] ?? false)) {
          await _firestore.collection('chats').doc(chatId).update({
            'isActive': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          print('✅ Reactivated chat: $chatId');
        }
      }

      return chatId;
    } catch (e) {
      print('❌ Error creating chat: $e');
      rethrow;
    }
  }

  // NEW METHOD: Specifically start chat with physician
  Future<String> startPhysicianChat(String motherId) async {
    try {
      final staff = await getAssignedStaff(motherId);

      if (staff['physician'] == null) {
        throw Exception('No physician assigned to mother: $motherId');
      }

      final physician = staff['physician'];
      final physicianId = physician['id'].toString();
      final physicianName =
          physician['fullName'] ?? physician['name'] ?? 'Physician';

      return await getOrCreateChat(
        motherId: motherId,
        staffId: physicianId,
        staffName: physicianName,
        staffType: 'physician',
      );
    } catch (e) {
      print('❌ Error starting physician chat: $e');
      rethrow;
    }
  }

  // NEW METHOD: Specifically start chat with FP worker
  Future<String> startFPWorkerChat(String motherId) async {
    try {
      final staff = await getAssignedStaff(motherId);

      if (staff['fpworker'] == null) {
        throw Exception('No FP worker assigned to mother: $motherId');
      }

      final fpWorker = staff['fpworker'];
      final fpWorkerId = fpWorker['id'].toString();
      final fpWorkerName =
          fpWorker['fullName'] ?? fpWorker['name'] ?? 'FP Worker';

      return await getOrCreateChat(
        motherId: motherId,
        staffId: fpWorkerId,
        staffName: fpWorkerName,
        staffType: 'fpworker',
      );
    } catch (e) {
      print('❌ Error starting FP worker chat: $e');
      rethrow;
    }
  }

  // Get all chats for a mother - OPTIMIZED
  Stream<QuerySnapshot> getMotherChats(String motherId) {
    return _firestore
        .collection('chats')
        .where('motherId', isEqualTo: motherId)
        .where('isActive', isEqualTo: true)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  // Get all chats for a staff member (physician or fpworker) - OPTIMIZED
  Stream<QuerySnapshot> getStaffChats(String staffId) {
    return _firestore
        .collection('chats')
        .where('staffId', isEqualTo: staffId)
        .where('isActive', isEqualTo: true)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  // Send message - OPTIMIZED
  Future<void> sendMessage({
    required String chatId,
    required String text,
    required String senderId,
    required String senderName,
    required String senderRole, // 'mother', 'physician', or 'fpworker'
  }) async {
    try {
      if (text.trim().isEmpty) {
        throw Exception('Message text cannot be empty');
      }

      final messageId = _firestore.collection('messages').doc().id;

      // Add message to messages collection
      await _firestore.collection('messages').doc(messageId).set({
        'id': messageId,
        'chatId': chatId,
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole,
        'text': text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'text',
        'read': false,
        'readBy': [],
      });

      // Update chat last message
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': text.trim(),
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastMessageSender': senderName,
        'lastMessageSenderRole': senderRole,
        'hasUnreadMessages': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Message sent to chat: $chatId by $senderName ($senderRole)');
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  // Get messages for a chat - UNCHANGED (already good)
  Stream<QuerySnapshot> getChatMessages(String chatId) {
    return _firestore
        .collection('messages')
        .where('chatId', isEqualTo: chatId)
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  // Get assigned staff for mother - IMPROVED with better logging
  Future<Map<String, dynamic>> getAssignedStaff(String motherId) async {
    try {
      final motherDoc =
          await _firestore.collection('mothers').doc(motherId).get();

      if (!motherDoc.exists) {
        print('❌ Mother document not found: $motherId');
        throw Exception('Mother not found');
      }

      final motherData = motherDoc.data()!;
      final physicianId = motherData['assignedPhysician']?.toString();
      final fpWorkerId = motherData['assignedFPWorker']?.toString();

      Map<String, dynamic> staff = {};
      bool hasAssignedStaff = false;

      // Get physician details
      if (physicianId != null &&
          physicianId.isNotEmpty &&
          physicianId != 'null') {
        final physicianDoc =
            await _firestore.collection('physicians').doc(physicianId).get();
        if (physicianDoc.exists) {
          staff['physician'] = {
            'id': physicianId,
            ...physicianDoc.data()!,
          };
          hasAssignedStaff = true;
          print(
              '✅ Found assigned physician: ${physicianDoc.data()?['fullName'] ?? physicianDoc.data()?['name']}');
        } else {
          print('⚠️ Physician document not found: $physicianId');
        }
      } else {
        print('⚠️ No physician assigned to mother: $motherId');
      }

      // Get FP worker details
      if (fpWorkerId != null && fpWorkerId.isNotEmpty && fpWorkerId != 'null') {
        final fpWorkerDoc =
            await _firestore.collection('fpworkers').doc(fpWorkerId).get();
        if (fpWorkerDoc.exists) {
          staff['fpworker'] = {
            'id': fpWorkerId,
            ...fpWorkerDoc.data()!,
          };
          hasAssignedStaff = true;
          print(
              '✅ Found assigned FP worker: ${fpWorkerDoc.data()?['fullName'] ?? fpWorkerDoc.data()?['name']}');
        } else {
          print('⚠️ FP Worker document not found: $fpWorkerId');
        }
      } else {
        print('⚠️ No FP worker assigned to mother: $motherId');
      }

      if (!hasAssignedStaff) {
        print('❌ No staff assigned to mother: $motherId');
      }

      return staff;
    } catch (e) {
      print('❌ Error getting assigned staff: $e');
      return {};
    }
  }

  // NEW METHOD: Check if mother has assigned physician
  Future<bool> hasAssignedPhysician(String motherId) async {
    try {
      final staff = await getAssignedStaff(motherId);
      return staff['physician'] != null;
    } catch (e) {
      print('❌ Error checking physician assignment: $e');
      return false;
    }
  }

  // NEW METHOD: Check if mother has assigned FP worker
  Future<bool> hasAssignedFPWorker(String motherId) async {
    try {
      final staff = await getAssignedStaff(motherId);
      return staff['fpworker'] != null;
    } catch (e) {
      print('❌ Error checking FP worker assignment: $e');
      return false;
    }
  }

  // Check if chat exists between mother and staff - OPTIMIZED
  Future<bool> doesChatExist(String motherId, String staffId) async {
    try {
      final chatId = _generateChatId(motherId, staffId);
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();
      return chatDoc.exists && (chatDoc.data()?['isActive'] ?? false);
    } catch (e) {
      print('❌ Error checking chat existence: $e');
      return false;
    }
  }

  // Get specific chat between mother and staff - OPTIMIZED
  Future<DocumentSnapshot> getSpecificChat(
      String motherId, String staffId) async {
    try {
      final chatId = _generateChatId(motherId, staffId);
      return await _firestore.collection('chats').doc(chatId).get();
    } catch (e) {
      print('❌ Error getting specific chat: $e');
      rethrow;
    }
  }

  // Initialize chat for mother with assigned staff - IMPROVED
  Future<void> initializeMotherChats(String motherId) async {
    try {
      final staff = await getAssignedStaff(motherId);
      bool initializedAny = false;

      if (staff['physician'] != null) {
        final physician = staff['physician'];
        await getOrCreateChat(
          motherId: motherId,
          staffId: physician['id'].toString(),
          staffName: physician['fullName'] ?? physician['name'] ?? 'Physician',
          staffType: 'physician',
        );
        initializedAny = true;
      }

      if (staff['fpworker'] != null) {
        final fpWorker = staff['fpworker'];
        await getOrCreateChat(
          motherId: motherId,
          staffId: fpWorker['id'].toString(),
          staffName: fpWorker['fullName'] ?? fpWorker['name'] ?? 'FP Worker',
          staffType: 'fpworker',
        );
        initializedAny = true;
      }

      if (initializedAny) {
        print('✅ Mother chats initialized for: $motherId');
      } else {
        print('⚠️ No staff assigned to initialize chats for: $motherId');
      }
    } catch (e) {
      print('❌ Error initializing mother chats: $e');
    }
  }

  // MARK: The following methods remain unchanged as they are already correct
  // Archive/disable chat (soft delete)
  Future<void> archiveChat(String chatId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'isActive': false,
        'archivedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Chat archived: $chatId');
    } catch (e) {
      print('❌ Error archiving chat: $e');
      rethrow;
    }
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatId, String readerId) async {
    try {
      final messages = await _firestore
          .collection('messages')
          .where('chatId', isEqualTo: chatId)
          .where('senderId', isNotEqualTo: readerId)
          .where('read', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (final doc in messages.docs) {
        batch.update(doc.reference, {
          'read': true,
          'readAt': FieldValue.serverTimestamp(),
          'readBy': FieldValue.arrayUnion([readerId])
        });
      }

      await batch.commit();

      // Update chat to indicate no unread messages
      await _firestore.collection('chats').doc(chatId).update({
        'hasUnreadMessages': false,
        'lastReadBy': readerId,
        'lastReadAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Messages marked as read in chat: $chatId by $readerId');
    } catch (e) {
      print('❌ Error marking messages as read: $e');
    }
  }

  // Helper method to generate consistent chat ID - UNCHANGED
  String _generateChatId(String user1, String user2) {
    final sortedIds = [user1, user2]..sort();
    return 'chat_${sortedIds[0]}_${sortedIds[1]}';
  }

  // Get current user ID - UNCHANGED
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  // Get user role from Firestore - UNCHANGED
  Future<String?> getUserRole(String userId) async {
    try {
      // Check in mothers collection
      final motherDoc =
          await _firestore.collection('mothers').doc(userId).get();
      if (motherDoc.exists) return 'mother';

      // Check in physicians collection
      final physicianDoc =
          await _firestore.collection('physicians').doc(userId).get();
      if (physicianDoc.exists) return 'physician';

      // Check in fpworkers collection
      final fpWorkerDoc =
          await _firestore.collection('fpworkers').doc(userId).get();
      if (fpWorkerDoc.exists) return 'fpworker';

      // Check in admins collection
      final adminDoc = await _firestore.collection('admins').doc(userId).get();
      if (adminDoc.exists) return 'admin';

      return null;
    } catch (e) {
      print('❌ Error getting user role: $e');
      return null;
    }
  }

  // ... (All other existing methods remain unchanged)
  // Only the key methods above were optimized for better physician chat handling
}
