import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_schema.dart';
import '../models/official_update_model.dart';

/// Reads and writes announcements and important notices in the
/// `announcements` collection.
class OfficialUpdateRepository {
  final FirebaseFirestore _firestore;

  OfficialUpdateRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _updates =>
      _firestore.collection(FirestoreCollections.announcements);

  List<OfficialUpdateModel> _map(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs
        .map((doc) => OfficialUpdateModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Updates an official can manage, newest first.
  Stream<List<OfficialUpdateModel>> watchForOfficial({
    required Set<String> scopeIds,
    required bool isStateAdministrator,
  }) {
    if (isStateAdministrator) {
      return _updates.snapshots().map(_sortNewestFirst);
    }

    final scopes = scopeIds
        .where((scope) => scope.trim().isNotEmpty && scope != '*')
        .toList();

    if (scopes.isEmpty) return Stream.value(const []);

    if (scopes.length > 30) {
      throw ArgumentError('A maximum of 30 scope IDs can be queried at once.');
    }

    return _updates
        .where('scopeId', whereIn: scopes)
        .snapshots()
        .map(_sortNewestFirst);
  }

  List<OfficialUpdateModel> _sortNewestFirst(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final items = _map(snapshot);
    items.sort((a, b) {
      final first = a.publishedAt ?? DateTime(9999);
      final second = b.publishedAt ?? DateTime(9999);
      return second.compareTo(first);
    });
    return items;
  }

  /// Published updates of one kind for a district, including state-wide
  /// ones. Pass a null district to receive state-wide updates only.
  Stream<List<OfficialUpdateModel>> watchPublished({
    required OfficialUpdateKind kind,
    required String? districtScopeId,
  }) {
    final scopes = <String>[
      OfficialUpdateModel.statewideScope,
      ?districtScopeId,
    ];

    return _updates
        .where('scopeId', whereIn: scopes)
        .where('publicationStatus', isEqualTo: UpdateStatus.published.code)
        .orderBy('publishedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              _map(snapshot).where((update) => update.kind == kind).toList(),
        );
  }

  Future<String> createDraft({
    required OfficialUpdateModel update,
    required String uid,
  }) async {
    _ensureValid(update);

    final document = _updates.doc();

    await document.set({
      ...update.toEditableFields(),
      'publicationStatus': UpdateStatus.draft.code,
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  Future<void> update({
    required OfficialUpdateModel update,
    required String uid,
  }) async {
    _ensureValid(update);

    await _updates.doc(update.id).update({
      ...update.toEditableFields(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setStatus({
    required String updateId,
    required UpdateStatus status,
    required String uid,
  }) async {
    final data = <String, dynamic>{
      'publicationStatus': status.code,
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (status == UpdateStatus.published) {
      data['publishedBy'] = uid;
      data['publishedAt'] = FieldValue.serverTimestamp();
    }

    await _updates.doc(updateId).update(data);
  }

  Future<void> deleteDraft(String updateId) async {
    await _updates.doc(updateId).delete();
  }

  void _ensureValid(OfficialUpdateModel update) {
    final problems = update.validate();
    if (problems.isNotEmpty) {
      throw ArgumentError(problems.join('\n'));
    }
  }
}
