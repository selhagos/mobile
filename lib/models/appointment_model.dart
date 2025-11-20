class Appointment {
  final String id;
  final String motherId;
  final String physicianId;
  final DateTime dateTime;
  final String reason;
  final String status; // scheduled, completed, cancelled
  final String? advice;

  Appointment({
    required this.id,
    required this.motherId,
    required this.physicianId,
    required this.dateTime,
    required this.reason,
    this.status = 'scheduled',
    this.advice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'motherId': motherId,
      'physicianId': physicianId,
      'dateTime': dateTime.toIso8601String(),
      'reason': reason,
      'status': status,
      'advice': advice,
    };
  }

  factory Appointment.fromMap(Map<String, dynamic> map) {
    return Appointment(
      id: map['id'],
      motherId: map['motherId'],
      physicianId: map['physicianId'],
      dateTime: DateTime.parse(map['dateTime']),
      reason: map['reason'],
      status: map['status'],
      advice: map['advice'],
    );
  }
}
