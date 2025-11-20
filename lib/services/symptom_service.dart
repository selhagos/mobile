import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/symptom_model.dart';
import '../models/advice_model.dart';

class SymptomService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Mother: Report a new symptom
  Future<String> reportSymptom(Symptom symptom) async {
    try {
      final docRef =
          await _firestore.collection('symptoms').add(symptom.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to report symptom: ${e.toString()}');
    }
  }

  // Physician: Get all symptoms assigned to them
  Stream<List<Symptom>> getSymptomsForPhysician(String physicianId) {
    return _firestore
        .collection('symptoms')
        .where('physicianId', isEqualTo: physicianId)
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getSymptomsForPhysician: $error');
      throw Exception('Failed to load symptoms: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Symptom.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for symptom ${doc.id}');
              } catch (e) {
                print('Error parsing symptom document ${doc.id}: $e');
                return null;
              }
            })
            .where((symptom) => symptom != null)
            .cast<Symptom>()
            .toList();
      } catch (e) {
        print('Error mapping symptoms: $e');
        return <Symptom>[];
      }
    });
  }

  // Mother: Get her own symptoms
  Stream<List<Symptom>> getSymptomsForMother(String motherId) {
    return _firestore
        .collection('symptoms')
        .where('motherId', isEqualTo: motherId)
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getSymptomsForMother: $error');
      throw Exception('Failed to load symptoms: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Symptom.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for symptom ${doc.id}');
              } catch (e) {
                print('Error parsing symptom document ${doc.id}: $e');
                return null;
              }
            })
            .where((symptom) => symptom != null)
            .cast<Symptom>()
            .toList();
      } catch (e) {
        print('Error mapping symptoms: $e');
        return <Symptom>[];
      }
    });
  }

  // Get a specific symptom by ID
  Future<Symptom?> getSymptomById(String symptomId) async {
    try {
      final doc = await _firestore.collection('symptoms').doc(symptomId).get();
      if (doc.exists && doc.data() != null) {
        return Symptom.fromMap(doc.id, doc.data()! as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print('Error getting symptom by ID: $e');
      throw Exception('Failed to get symptom: ${e.toString()}');
    }
  }

  // Physician: Give advice for a symptom
  Future<String> giveAdvice(Advice advice) async {
    try {
      // Add advice to advice collection
      final adviceRef =
          await _firestore.collection('advice').add(advice.toMap());

      // Update symptom status to 'responded'
      await _firestore.collection('symptoms').doc(advice.symptomId).update({
        'status': 'responded',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return adviceRef.id;
    } catch (e) {
      print('Error giving advice: $e');
      throw Exception('Failed to give advice: ${e.toString()}');
    }
  }

  // Get advice for a specific symptom
  Stream<List<Advice>> getAdviceForSymptom(String symptomId) {
    return _firestore
        .collection('advice')
        .where('symptomId', isEqualTo: symptomId)
        .orderBy('givenAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getAdviceForSymptom: $error');
      throw Exception('Failed to load advice: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Advice.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for advice ${doc.id}');
              } catch (e) {
                print('Error parsing advice document ${doc.id}: $e');
                return null;
              }
            })
            .where((advice) => advice != null)
            .cast<Advice>()
            .toList();
      } catch (e) {
        print('Error mapping advice: $e');
        return <Advice>[];
      }
    });
  }

  // Get all advice for a mother
  Stream<List<Advice>> getAdviceForMother(String motherId) {
    return _firestore
        .collection('advice')
        .where('motherId', isEqualTo: motherId)
        .orderBy('givenAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getAdviceForMother: $error');
      throw Exception('Failed to load advice: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Advice.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for advice ${doc.id}');
              } catch (e) {
                print('Error parsing advice document ${doc.id}: $e');
                return null;
              }
            })
            .where((advice) => advice != null)
            .cast<Advice>()
            .toList();
      } catch (e) {
        print('Error mapping advice: $e');
        return <Advice>[];
      }
    });
  }

  // Get all advice given by a physician
  Stream<List<Advice>> getAdviceByPhysician(String physicianId) {
    return _firestore
        .collection('advice')
        .where('physicianId', isEqualTo: physicianId)
        .orderBy('givenAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getAdviceByPhysician: $error');
      throw Exception('Failed to load advice: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Advice.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for advice ${doc.id}');
              } catch (e) {
                print('Error parsing advice document ${doc.id}: $e');
                return null;
              }
            })
            .where((advice) => advice != null)
            .cast<Advice>()
            .toList();
      } catch (e) {
        print('Error mapping advice: $e');
        return <Advice>[];
      }
    });
  }

  // Update symptom status
  Future<void> updateSymptomStatus(String symptomId, String status) async {
    try {
      await _firestore.collection('symptoms').doc(symptomId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating symptom status: $e');
      throw Exception('Failed to update symptom status: ${e.toString()}');
    }
  }

  // Get pending symptoms count for physician
  Stream<int> getPendingSymptomsCount(String physicianId) {
    return _firestore
        .collection('symptoms')
        .where('physicianId', isEqualTo: physicianId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .handleError((error) {
      print('Error in getPendingSymptomsCount: $error');
      return Stream.value(0);
    }).map((snapshot) => snapshot.docs.length);
  }

  // Get available physicians for mother to choose from
  Future<List<Map<String, dynamic>>> getAvailablePhysicians() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'physician')
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        if (data != null) {
          return {
            'id': doc.id,
            'name': data['fullName'] ?? 'Dr. Unknown',
            'specialization': data['specialization'] ?? 'General Physician',
            'hospital': data['hospital'] ?? 'Not specified',
            'email': data['email'] ?? '',
            'phone': data['phone'] ?? '',
          };
        }
        return {
          'id': doc.id,
          'name': 'Dr. Unknown',
          'specialization': 'General Physician',
          'hospital': 'Not specified',
          'email': '',
          'phone': '',
        };
      }).toList();
    } catch (e) {
      print('Error getting available physicians: $e');
      throw Exception('Failed to get physicians: ${e.toString()}');
    }
  }

  // Delete a symptom (for mothers)
  Future<void> deleteSymptom(String symptomId) async {
    try {
      await _firestore.collection('symptoms').doc(symptomId).delete();
    } catch (e) {
      print('Error deleting symptom: $e');
      throw Exception('Failed to delete symptom: ${e.toString()}');
    }
  }

  // Delete advice (for physicians)
  Future<void> deleteAdvice(String adviceId) async {
    try {
      await _firestore.collection('advice').doc(adviceId).delete();
    } catch (e) {
      print('Error deleting advice: $e');
      throw Exception('Failed to delete advice: ${e.toString()}');
    }
  }

  // Search symptoms by title or description
  Stream<List<Symptom>> searchSymptoms(String physicianId, String query) {
    if (query.isEmpty) {
      return getSymptomsForPhysician(physicianId);
    }

    return _firestore
        .collection('symptoms')
        .where('physicianId', isEqualTo: physicianId)
        .orderBy('title')
        .snapshots()
        .handleError((error) {
      print('Error in searchSymptoms: $error');
      throw Exception('Failed to search symptoms: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Symptom.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for symptom ${doc.id}');
              } catch (e) {
                print('Error parsing symptom document ${doc.id}: $e');
                return null;
              }
            })
            .where((symptom) => symptom != null)
            .where((symptom) {
              final symptomObj = symptom!;
              return symptomObj.title
                      .toLowerCase()
                      .contains(query.toLowerCase()) ||
                  symptomObj.description
                      .toLowerCase()
                      .contains(query.toLowerCase()) ||
                  (symptomObj.motherName
                          ?.toLowerCase()
                          .contains(query.toLowerCase()) ??
                      false);
            })
            .cast<Symptom>()
            .toList();
      } catch (e) {
        print('Error mapping search results: $e');
        return <Symptom>[];
      }
    });
  }

  // Get statistics for dashboard
  Future<Map<String, int>> getPhysicianStats(String physicianId) async {
    try {
      final symptomsSnapshot = await _firestore
          .collection('symptoms')
          .where('physicianId', isEqualTo: physicianId)
          .get();

      final total = symptomsSnapshot.docs.length;
      final pending = symptomsSnapshot.docs.where((doc) {
        final data = doc.data();
        return data != null && data['status'] == 'pending';
      }).length;
      final responded = symptomsSnapshot.docs.where((doc) {
        final data = doc.data();
        return data != null && data['status'] == 'responded';
      }).length;

      return {
        'total': total,
        'pending': pending,
        'responded': responded,
        'resolved': symptomsSnapshot.docs.where((doc) {
          final data = doc.data();
          return data != null && data['status'] == 'resolved';
        }).length,
      };
    } catch (e) {
      print('Error getting physician stats: $e');
      throw Exception('Failed to get statistics: ${e.toString()}');
    }
  }

  // Get recent symptoms for dashboard (last 7 days)
  Stream<List<Symptom>> getRecentSymptoms(String physicianId) {
    final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));

    return _firestore
        .collection('symptoms')
        .where('physicianId', isEqualTo: physicianId)
        .where('reportedAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(oneWeekAgo))
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getRecentSymptoms: $error');
      throw Exception('Failed to load recent symptoms: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Symptom.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for symptom ${doc.id}');
              } catch (e) {
                print('Error parsing symptom document ${doc.id}: $e');
                return null;
              }
            })
            .where((symptom) => symptom != null)
            .cast<Symptom>()
            .toList();
      } catch (e) {
        print('Error mapping recent symptoms: $e');
        return <Symptom>[];
      }
    });
  }

  // Mark symptom as read/unread
  Future<void> markSymptomAsRead(String symptomId, bool isRead) async {
    try {
      await _firestore.collection('symptoms').doc(symptomId).update({
        'isRead': isRead,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking symptom as read: $e');
      throw Exception('Failed to update symptom: ${e.toString()}');
    }
  }

  // Emergency: Get high priority symptoms
  Stream<List<Symptom>> getHighPrioritySymptoms(String physicianId) {
    return _firestore
        .collection('symptoms')
        .where('physicianId', isEqualTo: physicianId)
        .where('priority', isEqualTo: 'high')
        .where('status', isEqualTo: 'pending')
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .handleError((error) {
      print('Error in getHighPrioritySymptoms: $error');
      throw Exception(
          'Failed to load high priority symptoms: ${error.toString()}');
    }).map((snapshot) {
      try {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                if (data != null) {
                  return Symptom.fromMap(doc.id, data as Map<String, dynamic>);
                }
                throw FormatException(
                    'Document data is null for symptom ${doc.id}');
              } catch (e) {
                print('Error parsing symptom document ${doc.id}: $e');
                return null;
              }
            })
            .where((symptom) => symptom != null)
            .cast<Symptom>()
            .toList();
      } catch (e) {
        print('Error mapping high priority symptoms: $e');
        return <Symptom>[];
      }
    });
  }
}
