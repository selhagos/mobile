class Advice {
  final String? id;
  final String symptomId;
  final String physicianId;
  final String physicianName;
  final String motherId;
  final String motherName;
  final String adviceText;
  final String? prescription;
  final String? followUpDate;
  final DateTime givenAt;
  final String priority; // low, medium, high
  final String? notes;

  Advice({
    this.id,
    required this.symptomId,
    required this.physicianId,
    required this.physicianName,
    required this.motherId,
    required this.motherName,
    required this.adviceText,
    this.prescription,
    this.followUpDate,
    required this.givenAt,
    required this.priority,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'symptomId': symptomId,
      'physicianId': physicianId,
      'physicianName': physicianName,
      'motherId': motherId,
      'motherName': motherName,
      'adviceText': adviceText,
      'prescription': prescription,
      'followUpDate': followUpDate,
      'givenAt': givenAt.toIso8601String(),
      'priority': priority,
      'notes': notes,
    };
  }

  factory Advice.fromMap(String id, Map<String, dynamic> map) {
    return Advice(
      id: id,
      symptomId: map['symptomId'] ?? '',
      physicianId: map['physicianId'] ?? '',
      physicianName: map['physicianName'] ?? '',
      motherId: map['motherId'] ?? '',
      motherName: map['motherName'] ?? '',
      adviceText: map['adviceText'] ?? '',
      prescription: map['prescription'],
      followUpDate: map['followUpDate'],
      givenAt: DateTime.parse(map['givenAt']),
      priority: map['priority'] ?? 'medium',
      notes: map['notes'],
    );
  }

  Advice copyWith({
    String? id,
    String? symptomId,
    String? physicianId,
    String? physicianName,
    String? motherId,
    String? motherName,
    String? adviceText,
    String? prescription,
    String? followUpDate,
    DateTime? givenAt,
    String? priority,
    String? notes,
  }) {
    return Advice(
      id: id ?? this.id,
      symptomId: symptomId ?? this.symptomId,
      physicianId: physicianId ?? this.physicianId,
      physicianName: physicianName ?? this.physicianName,
      motherId: motherId ?? this.motherId,
      motherName: motherName ?? this.motherName,
      adviceText: adviceText ?? this.adviceText,
      prescription: prescription ?? this.prescription,
      followUpDate: followUpDate ?? this.followUpDate,
      givenAt: givenAt ?? this.givenAt,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
    );
  }

  // Helper method to get priority color
  static int getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return 0xFFFF5252; // Red
      case 'medium':
        return 0xFFFF9800; // Orange
      case 'low':
        return 0xFF4CAF50; // Green
      default:
        return 0xFF2196F3; // Blue
    }
  }

  // Helper method to get severity color
  static int getSeverityColor(String severity) {
    switch (severity) {
      case 'severe':
        return 0xFFF44336; // Red
      case 'moderate':
        return 0xFFFF9800; // Orange
      case 'mild':
        return 0xFF4CAF50; // Green
      default:
        return 0xFF9E9E9E; // Grey
    }
  }
}