class Symptom {
  final String? id;
  final String motherId;
  final String motherName;
  final String physicianId;
  final String physicianName;
  final String title;
  final String description;
  final String severity; // mild, moderate, severe
  final String status; // pending, reviewed, responded
  final DateTime reportedAt;
  final List<String>? symptoms;
  final Map<String, dynamic>? additionalInfo;

  Symptom({
    this.id,
    required this.motherId,
    required this.motherName,
    required this.physicianId,
    required this.physicianName,
    required this.title,
    required this.description,
    required this.severity,
    required this.status,
    required this.reportedAt,
    this.symptoms,
    this.additionalInfo,
  });

  Map<String, dynamic> toMap() {
    return {
      'motherId': motherId,
      'motherName': motherName,
      'physicianId': physicianId,
      'physicianName': physicianName,
      'title': title,
      'description': description,
      'severity': severity,
      'status': status,
      'reportedAt': reportedAt.toIso8601String(),
      'symptoms': symptoms,
      'additionalInfo': additionalInfo,
    };
  }

  factory Symptom.fromMap(String id, Map<String, dynamic> map) {
    return Symptom(
      id: id,
      motherId: map['motherId'] ?? '',
      motherName: map['motherName'] ?? '',
      physicianId: map['physicianId'] ?? '',
      physicianName: map['physicianName'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      severity: map['severity'] ?? 'mild',
      status: map['status'] ?? 'pending',
      reportedAt: DateTime.parse(map['reportedAt']),
      symptoms: List<String>.from(map['symptoms'] ?? []),
      additionalInfo: Map<String, dynamic>.from(map['additionalInfo'] ?? {}),
    );
  }

  Symptom copyWith({
    String? id,
    String? motherId,
    String? motherName,
    String? physicianId,
    String? physicianName,
    String? title,
    String? description,
    String? severity,
    String? status,
    DateTime? reportedAt,
    List<String>? symptoms,
    Map<String, dynamic>? additionalInfo,
  }) {
    return Symptom(
      id: id ?? this.id,
      motherId: motherId ?? this.motherId,
      motherName: motherName ?? this.motherName,
      physicianId: physicianId ?? this.physicianId,
      physicianName: physicianName ?? this.physicianName,
      title: title ?? this.title,
      description: description ?? this.description,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      reportedAt: reportedAt ?? this.reportedAt,
      symptoms: symptoms ?? this.symptoms,
      additionalInfo: additionalInfo ?? this.additionalInfo,
    );
  }
}