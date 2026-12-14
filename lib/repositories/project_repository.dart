import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/apartment.dart';
import '../models/construction_project.dart';

abstract interface class ProjectRepository {
  Stream<List<ConstructionProject>> watchProjects(String userId);

  Stream<List<Apartment>> watchApartments(String projectId);

  Future<void> saveApartment(Apartment apartment);

  Future<String> createProject({
    required String name,
    required String location,
    required double budget,
    required String ownerId,
  });
}

class FirestoreProjectRepository implements ProjectRepository {
  FirestoreProjectRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<List<ConstructionProject>> watchProjects(String userId) {
    return _firestore
        .collection('projects')
        .where('memberIds', arrayContains: userId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((document) {
            final data = Map<String, Object?>.from(document.data());
            data['createdAt'] = _dateString(data['createdAt']);
            return ConstructionProject.fromMap(document.id, data);
          }).toList(),
        );
  }

  @override
  Stream<List<Apartment>> watchApartments(String projectId) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('apartments')
        .orderBy('code')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => Apartment.fromMap(document.id, document.data()),
              )
              .toList(),
        );
  }

  @override
  Future<void> saveApartment(Apartment apartment) {
    final collection = _firestore
        .collection('projects')
        .doc(apartment.projectId)
        .collection('apartments');
    final document = apartment.id.isEmpty
        ? collection.doc()
        : collection.doc(apartment.id);
    return document.set({
      ...apartment.toMap(),
      'projectId': apartment.projectId,
    }, SetOptions(merge: true));
  }

  @override
  Future<String> createProject({
    required String name,
    required String location,
    required double budget,
    required String ownerId,
  }) async {
    final project = _firestore.collection('projects').doc();
    final batch = _firestore.batch();
    batch.set(project, {
      'name': name,
      'location': location,
      'memberIds': [ownerId],
      'budget': budget,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('users').doc(ownerId), {
      'projectIds': FieldValue.arrayUnion([project.id]),
    });
    await batch.commit();
    return project.id;
  }

  String _dateString(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    return value as String? ?? '';
  }
}
