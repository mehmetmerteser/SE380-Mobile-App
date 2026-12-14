class WorkerAttendance {
  const WorkerAttendance({
    required this.id,
    required this.projectId,
    required this.workerId,
    required this.workDate,
    required this.checkInAt,
    this.checkOutAt,
  });

  final String id;
  final String projectId;
  final String workerId;
  final DateTime workDate;
  final DateTime checkInAt;
  final DateTime? checkOutAt;

  bool get isActive => checkOutAt == null;

  factory WorkerAttendance.fromMap(String id, Map<String, Object?> map) {
    return WorkerAttendance(
      id: id,
      projectId: map['projectId'] as String? ?? '',
      workerId: map['workerId'] as String? ?? '',
      workDate: _date(map['workDate']),
      checkInAt: _date(map['checkInAt']),
      checkOutAt: map['checkOutAt'] == null ? null : _date(map['checkOutAt']),
    );
  }
}

class WorkerAnnouncement {
  const WorkerAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required this.publishedAt,
    this.isImportant = false,
  });

  final String id;
  final String title;
  final String message;
  final DateTime publishedAt;
  final bool isImportant;

  factory WorkerAnnouncement.fromMap(String id, Map<String, Object?> map) {
    return WorkerAnnouncement(
      id: id,
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      publishedAt: _date(map['publishedAt']),
      isImportant: map['isImportant'] as bool? ?? false,
    );
  }
}

DateTime _date(Object? value) {
  return DateTime.tryParse(value as String? ?? '') ??
      DateTime.fromMillisecondsSinceEpoch(0);
}
