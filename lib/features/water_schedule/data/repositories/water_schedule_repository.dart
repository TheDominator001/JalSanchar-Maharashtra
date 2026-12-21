import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_schema.dart';
import '../models/water_schedule_model.dart';

/// Reads and writes `water_supply_schedules`.
///
/// Every query is shaped to match the Firestore rules: the Personal
/// Administrator may list everything, scoped officials must filter by their
/// own scope IDs, and citizens may only list published schedules for one
/// district.
class WaterScheduleRepository {
  final FirebaseFirestore _firestore;

  WaterScheduleRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _schedules =>
      _firestore.collection(FirestoreCollections.waterSupplySchedules);

  List<WaterScheduleModel> _map(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs
        .map((doc) => WaterScheduleModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Schedules an official can manage.
  Stream<List<WaterScheduleModel>> watchForOfficial({
    required Set<String> scopeIds,
    required bool hasGlobalAccess,
  }) {
    if (hasGlobalAccess) {
      return _schedules
          .orderBy('effectiveFrom', descending: true)
          .snapshots()
          .map(_map);
    }

    final scopes = scopeIds
        .where((scope) => scope.trim().isNotEmpty && scope != '*')
        .toList();

    if (scopes.isEmpty) return Stream.value(const []);

    if (scopes.length > 30) {
      throw ArgumentError('A maximum of 30 scope IDs can be queried at once.');
    }

    return _schedules
        .where('scopeId', whereIn: scopes)
        .orderBy('effectiveFrom', descending: true)
        .snapshots()
        .map(_map);
  }

  /// Published schedules for one district, newest first.
  Stream<List<WaterScheduleModel>> watchPublished(String scopeId) {
    return _schedules
        .where('scopeId', isEqualTo: scopeId)
        .where('publicationStatus', isEqualTo: ScheduleStatus.published.code)
        .orderBy('effectiveFrom', descending: true)
        .snapshots()
        .map(_map);
  }

  /// Creates a draft schedule and returns its ID.
  Future<String> createDraft({
    required WaterScheduleModel schedule,
    required String uid,
  }) async {
    _ensureValid(schedule);

    final document = _schedules.doc();

    await document.set({
      ...schedule.toEditableFields(),
      'publicationStatus': ScheduleStatus.draft.code,
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  /// Updates the editable fields of an existing schedule.
  Future<void> update({
    required WaterScheduleModel schedule,
    required String uid,
  }) async {
    _ensureValid(schedule);

    await _schedules.doc(schedule.id).update({
      ...schedule.toEditableFields(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Changes the publication state of a schedule.
  Future<void> setStatus({
    required String scheduleId,
    required ScheduleStatus status,
    required String uid,
  }) async {
    final data = <String, dynamic>{
      'publicationStatus': status.code,
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (status == ScheduleStatus.published) {
      data['publishedBy'] = uid;
      data['publishedAt'] = FieldValue.serverTimestamp();
    }

    await _schedules.doc(scheduleId).update(data);
  }

  /// Deletes a schedule that was never published.
  Future<void> deleteDraft(String scheduleId) async {
    await _schedules.doc(scheduleId).delete();
  }

  void _ensureValid(WaterScheduleModel schedule) {
    final problems = schedule.validate();
    if (problems.isNotEmpty) {
      throw ArgumentError(problems.join('\n'));
    }
  }
}
