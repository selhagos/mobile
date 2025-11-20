// lib/models/physician_model.dart
class Physician {
  String id;
  String name;
  String email;
  String specialization;
  DateTime? createdAt;

  Physician({
    required this.id,
    required this.name,
    required this.email,
    required this.specialization,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'specialization': specialization,
      'createdAt': createdAt,
    };
  }

  factory Physician.fromMap(Map<String, dynamic> map) {
    return Physician(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      specialization: map['specialization'] ?? '',
      createdAt: map['createdAt']?.toDate(),
    );
  }
}
