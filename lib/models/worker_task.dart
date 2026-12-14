enum WorkerTaskStatus {
  assigned,
  inProgress,
  completed;

  static WorkerTaskStatus fromValue(String? value) {
    return WorkerTaskStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => WorkerTaskStatus.assigned,
    );
  }
}

enum WorkerTaskPriority {
  low,
  normal,
  high;

  static WorkerTaskPriority fromValue(String? value) {
    return WorkerTaskPriority.values.firstWhere(
      (priority) => priority.name == value,
      orElse: () => WorkerTaskPriority.normal,
    );
  }
}

class WorkerTask {
  const WorkerTask({
    required this.id,
    required this.projectId,
    required this.workerId,
    required this.workerName,
    required this.title,
    required this.description,
    required this.location,
    required this.dueDate,
    required this.status,
    required this.priority,
    required this.assignedById,
    required this.assignedByName,
  });

  final String id;
  final String projectId;
  final String workerId;
  final String workerName;
  final String title;
  final String description;
  final String location;
  final DateTime dueDate;
  final WorkerTaskStatus status;
  final WorkerTaskPriority priority;
  final String assignedById;
  final String assignedByName;

  bool get isCompleted => status == WorkerTaskStatus.completed;

  WorkerTask copyWith({WorkerTaskStatus? status}) {
    return WorkerTask(
      id: id,
      projectId: projectId,
      workerId: workerId,
      workerName: workerName,
      title: title,
      description: description,
      location: location,
      dueDate: dueDate,
      status: status ?? this.status,
      priority: priority,
      assignedById: assignedById,
      assignedByName: assignedByName,
    );
  }

  factory WorkerTask.fromMap(String id, Map<String, Object?> map) {
    return WorkerTask(
      id: id,
      projectId: map['projectId'] as String? ?? '',
      workerId: map['workerId'] as String? ?? '',
      workerName: map['workerName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      location: map['location'] as String? ?? '',
      dueDate:
          DateTime.tryParse(map['dueDate'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      status: WorkerTaskStatus.fromValue(map['status'] as String?),
      priority: WorkerTaskPriority.fromValue(map['priority'] as String?),
      assignedById: map['assignedById'] as String? ?? '',
      assignedByName: map['assignedByName'] as String? ?? 'Şantiye yöneticisi',
    );
  }

  Map<String, Object?> toMap() {
    return {
      'projectId': projectId,
      'workerId': workerId,
      'workerName': workerName,
      'title': title,
      'description': description,
      'location': location,
      'dueDate': dueDate.toIso8601String(),
      'status': status.name,
      'priority': priority.name,
      'assignedById': assignedById,
      'assignedByName': assignedByName,
    };
  }
}
