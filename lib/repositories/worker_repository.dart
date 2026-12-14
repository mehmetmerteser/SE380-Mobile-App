import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/payment_records.dart';
import '../models/worker_activity.dart';
import '../models/worker_task.dart';

abstract interface class WorkerRepository {
  Stream<List<WorkerTask>> watchTasks({
    required String projectId,
    required String workerId,
  });

  Stream<List<WorkerPayment>> watchPayments({
    required String projectId,
    required String workerId,
  });

  Stream<WorkerAttendance?> watchTodayAttendance({
    required String projectId,
    required String workerId,
  });

  Stream<List<WorkerAnnouncement>> watchAnnouncements(String projectId);

  Future<void> updateTaskStatus({
    required String projectId,
    required String taskId,
    required WorkerTaskStatus status,
  });

  Future<void> startShift({
    required String projectId,
    required String workerId,
  });

  Future<void> endShift({required String projectId, required String workerId});

  Future<void> submitDailyReport({
    required String projectId,
    required String workerId,
    required String summary,
    required String blockers,
  });

  Future<void> submitMaterialRequest({
    required String projectId,
    required String workerId,
    required String material,
    required String quantity,
    required String note,
  });

  Future<void> submitIssueReport({
    required String projectId,
    required String workerId,
    required String category,
    required String location,
    required String description,
    required bool isUrgent,
  });
}

class FirestoreWorkerRepository implements WorkerRepository {
  FirestoreWorkerRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _tasks(String projectId) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('workerTasks');
  }

  CollectionReference<Map<String, dynamic>> _payments(String projectId) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('workerPayments');
  }

  CollectionReference<Map<String, dynamic>> _projectCollection(
    String projectId,
    String collection,
  ) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection(collection);
  }

  @override
  Stream<List<WorkerTask>> watchTasks({
    required String projectId,
    required String workerId,
  }) {
    return _tasks(projectId)
        .where('workerId', isEqualTo: workerId)
        .snapshots()
        .map((snapshot) {
          final tasks = snapshot.docs.map((document) {
            final data = Map<String, Object?>.from(document.data());
            final dueDate = data['dueDate'];
            if (dueDate is Timestamp) {
              data['dueDate'] = dueDate.toDate().toIso8601String();
            }
            return WorkerTask.fromMap(document.id, data);
          }).toList();
          tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
          return tasks;
        });
  }

  @override
  Stream<List<WorkerPayment>> watchPayments({
    required String projectId,
    required String workerId,
  }) {
    return _payments(projectId)
        .where('workerId', isEqualTo: workerId)
        .snapshots()
        .map((snapshot) {
          final payments = snapshot.docs.map((document) {
            final data = Map<String, Object?>.from(document.data());
            for (final field in ['periodStart', 'periodEnd']) {
              final value = data[field];
              if (value is Timestamp) {
                data[field] = value.toDate().toIso8601String();
              }
            }
            return WorkerPayment.fromMap(document.id, data);
          }).toList();
          payments.sort((a, b) => b.periodEnd.compareTo(a.periodEnd));
          return payments;
        });
  }

  @override
  Stream<WorkerAttendance?> watchTodayAttendance({
    required String projectId,
    required String workerId,
  }) {
    final today = DateTime.now();
    final documentId = '${workerId}_${_dayKey(today)}';
    return _projectCollection(
      projectId,
      'workerAttendance',
    ).doc(documentId).snapshots().map((document) {
      final rawData = document.data();
      if (!document.exists || rawData == null) return null;
      final data = Map<String, Object?>.from(rawData);
      for (final field in ['workDate', 'checkInAt', 'checkOutAt']) {
        final value = data[field];
        if (value is Timestamp) {
          data[field] = value.toDate().toIso8601String();
        }
      }
      return WorkerAttendance.fromMap(document.id, data);
    });
  }

  @override
  Stream<List<WorkerAnnouncement>> watchAnnouncements(String projectId) {
    return _projectCollection(projectId, 'announcements').snapshots().map((
      snapshot,
    ) {
      final announcements = snapshot.docs.map((document) {
        final data = Map<String, Object?>.from(document.data());
        final publishedAt = data['publishedAt'];
        if (publishedAt is Timestamp) {
          data['publishedAt'] = publishedAt.toDate().toIso8601String();
        }
        return WorkerAnnouncement.fromMap(document.id, data);
      }).toList();
      announcements.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      return announcements;
    });
  }

  @override
  Future<void> updateTaskStatus({
    required String projectId,
    required String taskId,
    required WorkerTaskStatus status,
  }) {
    return _tasks(projectId).doc(taskId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> startShift({
    required String projectId,
    required String workerId,
  }) {
    final now = DateTime.now();
    final documentId = '${workerId}_${_dayKey(now)}';
    return _projectCollection(
      projectId,
      'workerAttendance',
    ).doc(documentId).set({
      'projectId': projectId,
      'workerId': workerId,
      'workDate': Timestamp.fromDate(DateTime(now.year, now.month, now.day)),
      'checkInAt': FieldValue.serverTimestamp(),
      'checkOutAt': null,
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> endShift({required String projectId, required String workerId}) {
    final now = DateTime.now();
    final documentId = '${workerId}_${_dayKey(now)}';
    return _projectCollection(
      projectId,
      'workerAttendance',
    ).doc(documentId).update({
      'checkOutAt': FieldValue.serverTimestamp(),
      'status': 'completed',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> submitDailyReport({
    required String projectId,
    required String workerId,
    required String summary,
    required String blockers,
  }) {
    return _projectCollection(projectId, 'workerReports').add({
      'projectId': projectId,
      'workerId': workerId,
      'summary': summary,
      'blockers': blockers,
      'reportedAt': FieldValue.serverTimestamp(),
      'status': 'submitted',
    });
  }

  @override
  Future<void> submitMaterialRequest({
    required String projectId,
    required String workerId,
    required String material,
    required String quantity,
    required String note,
  }) {
    return _projectCollection(projectId, 'materialRequests').add({
      'projectId': projectId,
      'workerId': workerId,
      'material': material,
      'quantity': quantity,
      'note': note,
      'status': 'pending',
      'requestedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> submitIssueReport({
    required String projectId,
    required String workerId,
    required String category,
    required String location,
    required String description,
    required bool isUrgent,
  }) {
    return _projectCollection(projectId, 'workerIssues').add({
      'projectId': projectId,
      'workerId': workerId,
      'category': category,
      'location': location,
      'description': description,
      'isUrgent': isUrgent,
      'status': 'open',
      'reportedAt': FieldValue.serverTimestamp(),
    });
  }
}

String _dayKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}$month$day';
}
