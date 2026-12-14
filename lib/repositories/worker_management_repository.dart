import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/worker_task.dart';

abstract interface class WorkerManagementRepository {
  Stream<List<AppUser>> watchWorkers(String projectId);

  Stream<List<WorkerTask>> watchProjectTasks(String projectId);

  Future<void> assignTask(WorkerTask task);
}

class FirestoreWorkerManagementRepository
    implements WorkerManagementRepository {
  FirestoreWorkerManagementRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<List<AppUser>> watchWorkers(String projectId) {
    return _firestore
        .collection('users')
        .where('projectIds', arrayContains: projectId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map(
                    (document) => AppUser.fromMap(document.id, document.data()),
                  )
                  .where((user) => user.role == UserRole.worker)
                  .toList()
                ..sort((a, b) => a.name.compareTo(b.name)),
        );
  }

  @override
  Stream<List<WorkerTask>> watchProjectTasks(String projectId) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('workerTasks')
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
  Future<void> assignTask(WorkerTask task) {
    final collection = _firestore
        .collection('projects')
        .doc(task.projectId)
        .collection('workerTasks');
    final document = task.id.isEmpty
        ? collection.doc()
        : collection.doc(task.id);
    final data = task.toMap();
    data['dueDate'] = Timestamp.fromDate(task.dueDate);
    data['assignedAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    return document.set(data);
  }
}
