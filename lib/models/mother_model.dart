// lib/models/mother_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Mother {
  String id;
  String name;
  String email;
  String? assignedPhysicianId; // This is the key field for physician assignment
  DateTime? createdAt;
  DateTime? updatedAt;
  String? phone;
  int? age;
  int? pregnancyWeek;
  DateTime? dueDate;
  String? address;
  String? emergencyContact;
  String? bloodGroup;
  List<String>? medicalHistory;
  List<String>? allergies;
  bool? isActive;

  Mother({
    required this.id,
    required this.name,
    required this.email,
    this.assignedPhysicianId,
    this.createdAt,
    this.updatedAt,
    this.phone,
    this.age,
    this.pregnancyWeek,
    this.dueDate,
    this.address,
    this.emergencyContact,
    this.bloodGroup,
    this.medicalHistory,
    this.allergies,
    this.isActive = true,
  });

  // Convert Mother object to Map for Firestore
  Map<String, dynamic> toMap() {
    try {
      final map = <String, dynamic>{
        'id': id,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'assignedPhysicianId': assignedPhysicianId,
        'isActive': isActive ?? true,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add createdAt only if it's a new document
      if (createdAt != null) {
        map['createdAt'] = Timestamp.fromDate(createdAt!);
      } else {
        map['createdAt'] = FieldValue.serverTimestamp();
      }

      // Add optional fields if they exist
      if (phone != null && phone!.isNotEmpty) {
        map['phone'] = phone!.trim();
      }
      if (age != null && age! > 0) {
        map['age'] = age;
      }
      if (pregnancyWeek != null && pregnancyWeek! >= 0) {
        map['pregnancyWeek'] = pregnancyWeek;
      }
      if (dueDate != null) {
        map['dueDate'] = Timestamp.fromDate(dueDate!);
      }
      if (address != null && address!.isNotEmpty) {
        map['address'] = address!.trim();
      }
      if (emergencyContact != null && emergencyContact!.isNotEmpty) {
        map['emergencyContact'] = emergencyContact!.trim();
      }
      if (bloodGroup != null && bloodGroup!.isNotEmpty) {
        map['bloodGroup'] = bloodGroup!.trim().toUpperCase();
      }
      if (medicalHistory != null && medicalHistory!.isNotEmpty) {
        map['medicalHistory'] = medicalHistory!
            .map((history) => history.trim())
            .where((history) => history.isNotEmpty)
            .toList();
      }
      if (allergies != null && allergies!.isNotEmpty) {
        map['allergies'] = allergies!
            .map((allergy) => allergy.trim())
            .where((allergy) => allergy.isNotEmpty)
            .toList();
      }

      return map;
    } catch (e) {
      print('❌ Error converting Mother to map: $e');
      throw FormatException('Failed to convert Mother to map: $e');
    }
  }

  // Create Mother object from Firestore DocumentSnapshot
  factory Mother.fromFirestore(DocumentSnapshot doc) {
    try {
      final map = doc.data() as Map<String, dynamic>? ?? {};

      // Validate required fields
      if (map['id'] == null || map['name'] == null || map['email'] == null) {
        throw FormatException(
            'Missing required fields in Mother document ${doc.id}');
      }

      return Mother(
        id: map['id'] as String,
        name: map['name'] as String,
        email: map['email'] as String,
        assignedPhysicianId: map['assignedPhysicianId'] as String?,
        phone: map['phone'] as String?,
        age: (map['age'] as num?)?.toInt(),
        pregnancyWeek: (map['pregnancyWeek'] as num?)?.toInt(),
        dueDate: (map['dueDate'] as Timestamp?)?.toDate(),
        address: map['address'] as String?,
        emergencyContact: map['emergencyContact'] as String?,
        bloodGroup: map['bloodGroup'] as String?,
        medicalHistory:
            (map['medicalHistory'] as List<dynamic>?)?.cast<String>(),
        allergies: (map['allergies'] as List<dynamic>?)?.cast<String>(),
        isActive: map['isActive'] as bool? ?? true,
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      );
    } catch (e) {
      print('❌ Error creating Mother from Firestore document ${doc.id}: $e');
      throw FormatException('Failed to create Mother from Firestore: $e');
    }
  }

  // Create Mother object from Map (for JSON or other map sources)
  factory Mother.fromMap(Map<String, dynamic> map) {
    try {
      // Validate required fields
      if (map['id'] == null || map['name'] == null || map['email'] == null) {
        throw FormatException('Missing required fields in Mother map');
      }

      return Mother(
        id: map['id'] as String,
        name: map['name'] as String,
        email: map['email'] as String,
        assignedPhysicianId: map['assignedPhysicianId'] as String?,
        phone: map['phone'] as String?,
        age: (map['age'] as num?)?.toInt(),
        pregnancyWeek: (map['pregnancyWeek'] as num?)?.toInt(),
        dueDate: map['dueDate'] is Timestamp
            ? (map['dueDate'] as Timestamp).toDate()
            : (map['dueDate'] as DateTime?),
        address: map['address'] as String?,
        emergencyContact: map['emergencyContact'] as String?,
        bloodGroup: map['bloodGroup'] as String?,
        medicalHistory:
            (map['medicalHistory'] as List<dynamic>?)?.cast<String>(),
        allergies: (map['allergies'] as List<dynamic>?)?.cast<String>(),
        isActive: map['isActive'] as bool? ?? true,
        createdAt: map['createdAt'] is Timestamp
            ? (map['createdAt'] as Timestamp).toDate()
            : (map['createdAt'] as DateTime?),
        updatedAt: map['updatedAt'] is Timestamp
            ? (map['updatedAt'] as Timestamp).toDate()
            : (map['updatedAt'] as DateTime?),
      );
    } catch (e) {
      print('❌ Error creating Mother from map: $e');
      throw FormatException('Failed to create Mother from map: $e');
    }
  }

  // Create a copy of Mother with updated fields
  Mother copyWith({
    String? id,
    String? name,
    String? email,
    String? assignedPhysicianId,
    String? phone,
    int? age,
    int? pregnancyWeek,
    DateTime? dueDate,
    String? address,
    String? emergencyContact,
    String? bloodGroup,
    List<String>? medicalHistory,
    List<String>? allergies,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Mother(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      assignedPhysicianId: assignedPhysicianId ?? this.assignedPhysicianId,
      phone: phone ?? this.phone,
      age: age ?? this.age,
      pregnancyWeek: pregnancyWeek ?? this.pregnancyWeek,
      dueDate: dueDate ?? this.dueDate,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      medicalHistory: medicalHistory ?? this.medicalHistory,
      allergies: allergies ?? this.allergies,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Check if mother has an assigned physician
  bool get hasAssignedPhysician {
    return assignedPhysicianId != null &&
        assignedPhysicianId!.isNotEmpty &&
        assignedPhysicianId != 'null';
  }

  // Get trimester based on pregnancy week
  String get trimester {
    if (pregnancyWeek == null) return 'Not specified';
    if (pregnancyWeek! <= 12) return 'First Trimester';
    if (pregnancyWeek! <= 27) return 'Second Trimester';
    return 'Third Trimester';
  }

  // Calculate progress percentage (0-100)
  double get pregnancyProgress {
    if (pregnancyWeek == null) return 0.0;
    return (pregnancyWeek! / 40 * 100).clamp(0.0, 100.0);
  }

  // Check if mother has due date approaching (within 2 weeks)
  bool get isDueDateApproaching {
    if (dueDate == null) return false;
    final now = DateTime.now();
    final difference = dueDate!.difference(now).inDays;
    return difference >= 0 && difference <= 14;
  }

  // Get days until due date
  int? get daysUntilDue {
    if (dueDate == null) return null;
    final now = DateTime.now();
    return dueDate!.difference(now).inDays;
  }

  // Validate mother data
  List<String> validate() {
    final errors = <String>[];

    if (id.isEmpty) {
      errors.add('Mother ID is required');
    }

    if (name.isEmpty) {
      errors.add('Name is required');
    } else if (name.length < 2) {
      errors.add('Name must be at least 2 characters long');
    }

    if (email.isEmpty) {
      errors.add('Email is required');
    } else if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      errors.add('Invalid email format');
    }

    if (phone != null && phone!.isNotEmpty) {
      if (!RegExp(r'^[0-9+\-\s()]{10,}$').hasMatch(phone!)) {
        errors.add('Invalid phone number format');
      }
    }

    if (age != null && (age! < 15 || age! > 50)) {
      errors.add('Age must be between 15 and 50');
    }

    if (pregnancyWeek != null && (pregnancyWeek! < 0 || pregnancyWeek! > 42)) {
      errors.add('Pregnancy week must be between 0 and 42');
    }

    if (dueDate != null && dueDate!.isBefore(DateTime.now())) {
      errors.add('Due date cannot be in the past');
    }

    if (bloodGroup != null && bloodGroup!.isNotEmpty) {
      final validBloodGroups = [
        'A+',
        'A-',
        'B+',
        'B-',
        'AB+',
        'AB-',
        'O+',
        'O-'
      ];
      if (!validBloodGroups.contains(bloodGroup!.toUpperCase())) {
        errors.add('Invalid blood group');
      }
    }

    return errors;
  }

  // Check if mother data is valid
  bool get isValid {
    return validate().isEmpty;
  }

  // Convert to JSON for API calls
  Map<String, dynamic> toJson() {
    return toMap();
  }

  // Create from JSON
  factory Mother.fromJson(Map<String, dynamic> json) {
    return Mother.fromMap(json);
  }

  // Get summary information for display
  Map<String, dynamic> get summary {
    return {
      'id': id,
      'name': name,
      'email': email,
      'hasPhysician': hasAssignedPhysician,
      'pregnancyWeek': pregnancyWeek,
      'trimester': trimester,
      'progress': pregnancyProgress,
      'isDueSoon': isDueDateApproaching,
      'daysUntilDue': daysUntilDue,
      'isActive': isActive ?? true,
    };
  }

  // Check if mother needs immediate attention
  bool get needsAttention {
    return isDueDateApproaching ||
        (pregnancyWeek != null && pregnancyWeek! >= 37) ||
        (medicalHistory?.isNotEmpty == true) ||
        (allergies?.isNotEmpty == true);
  }

  // Get priority level for triage
  String get priority {
    if (isDueDateApproaching) return 'high';
    if (pregnancyWeek != null && pregnancyWeek! >= 37) return 'medium';
    if (medicalHistory?.isNotEmpty == true || allergies?.isNotEmpty == true)
      return 'low';
    return 'normal';
  }

  @override
  String toString() {
    return 'Mother(id: $id, name: $name, email: $email, hasPhysician: $hasAssignedPhysician, pregnancyWeek: $pregnancyWeek)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Mother && other.id == id;
  }

  @override
  int get hashCode {
    return id.hashCode;
  }

  // Static methods for batch operations

  // Create list of mothers from QuerySnapshot
  static List<Mother> fromQuerySnapshot(QuerySnapshot snapshot) {
    try {
      return snapshot.docs.map((doc) => Mother.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error creating Mothers from QuerySnapshot: $e');
      return [];
    }
  }

  // Create list of mothers from List of maps
  static List<Mother> fromList(List<Map<String, dynamic>> list) {
    try {
      return list.map((map) => Mother.fromMap(map)).toList();
    } catch (e) {
      print('❌ Error creating Mothers from list: $e');
      return [];
    }
  }

  // Convert list of mothers to list of maps
  static List<Map<String, dynamic>> toListMap(List<Mother> mothers) {
    try {
      return mothers.map((mother) => mother.toMap()).toList();
    } catch (e) {
      print('❌ Error converting Mothers to list map: $e');
      return [];
    }
  }

  // Empty mother factory for initialization
  factory Mother.empty() {
    return Mother(
      id: '',
      name: '',
      email: '',
      isActive: true,
    );
  }

  // Check if mother is empty (not saved yet)
  bool get isEmpty {
    return id.isEmpty;
  }

  // Create mother from user registration data
  factory Mother.fromRegistration({
    required String id,
    required String name,
    required String email,
    String? phone,
    int? age,
  }) {
    return Mother(
      id: id,
      name: name,
      email: email,
      phone: phone,
      age: age,
      isActive: true,
      createdAt: DateTime.now(),
    );
  }

  // Update mother with physician assignment
  Mother assignPhysician(String physicianId) {
    return copyWith(
      assignedPhysicianId: physicianId,
      updatedAt: DateTime.now(),
    );
  }

  // Remove physician assignment
  Mother removePhysician() {
    return copyWith(
      assignedPhysicianId: null,
      updatedAt: DateTime.now(),
    );
  }

  // Update pregnancy information
  Mother updatePregnancyInfo({
    int? pregnancyWeek,
    DateTime? dueDate,
  }) {
    return copyWith(
      pregnancyWeek: pregnancyWeek,
      dueDate: dueDate,
      updatedAt: DateTime.now(),
    );
  }

  // Add medical history entry
  Mother addMedicalHistory(String entry) {
    final updatedHistory = List<String>.from(medicalHistory ?? []);
    updatedHistory.add(entry.trim());
    return copyWith(
      medicalHistory: updatedHistory,
      updatedAt: DateTime.now(),
    );
  }

  // Add allergy
  Mother addAllergy(String allergy) {
    final updatedAllergies = List<String>.from(allergies ?? []);
    updatedAllergies.add(allergy.trim());
    return copyWith(
      allergies: updatedAllergies,
      updatedAt: DateTime.now(),
    );
  }

  // Deactivate mother account
  Mother deactivate() {
    return copyWith(
      isActive: false,
      updatedAt: DateTime.now(),
    );
  }

  // Reactivate mother account
  Mother reactivate() {
    return copyWith(
      isActive: true,
      updatedAt: DateTime.now(),
    );
  }
}
