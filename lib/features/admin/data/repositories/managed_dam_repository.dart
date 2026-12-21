import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/managed_dam_model.dart';

class ManagedDamRepository {
  final FirebaseFirestore _firestore;

  ManagedDamRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _dams =>
      _firestore.collection('dams');

  /// Streams dams belonging to the official's authorized scopes.
  ///
  /// The Personal Administrator can view all records.
  /// Other officials must have explicitly assigned scope IDs.
  Stream<List<ManagedDamModel>> watchDams({
    required Set<String> scopeIds,
    bool hasGlobalAccess = false,
  }) {
    if (hasGlobalAccess) {
      return _dams.snapshots().map(_mapDocuments);
    }

    final scopes = scopeIds
        .where((scope) => scope.trim().isNotEmpty && scope != '*')
        .toList();

    if (scopes.isEmpty) {
      return Stream.value(<ManagedDamModel>[]);
    }

    if (scopes.length > 30) {
      throw ArgumentError('A maximum of 30 scope IDs can be queried at once.');
    }

    return _dams
        .where('scopeId', whereIn: scopes)
        .snapshots()
        .map(_mapDocuments);
  }

  /// Retrieves a single dam.
  Future<ManagedDamModel?> getDam(String damId) async {
    final document = await _dams.doc(damId).get();

    if (!document.exists) return null;

    return ManagedDamModel.fromFirestore(document);
  }

  /// Adds a new dam record.
  Future<String> addDam({required ManagedDamModel dam}) async {
    _validateDam(dam);

    final document = _dams.doc(dam.damId.trim());

    await document.set(dam.toFirestore());

    return document.id;
  }

  /// Updates an existing dam record.
  Future<void> updateDam({required ManagedDamModel dam}) async {
    _validateDam(dam);

    if (dam.damId.trim().isEmpty) {
      throw ArgumentError('Dam ID cannot be empty.');
    }

    final document = _dams.doc(dam.damId.trim());

    final existing = await document.get();

    if (!existing.exists) {
      throw StateError('Dam record does not exist.');
    }

    final data = dam.toFirestore();

    // Preserve the original creation timestamp and creator.
    data.remove('createdAt');
    data.remove('createdBy');

    // Verification and publication change only through setPublication.
    data.remove('verificationStatus');
    data.remove('publicationStatus');
    data.remove('lastVerifiedAt');

    await document.update(data);
  }

  /// Publishes a dam to citizens (marking it verified) or takes it back to
  /// draft. Only the Personal Administrator may do this.
  Future<void> setPublication({
    required String damId,
    required bool publish,
    required String uid,
  }) async {
    final data = <String, dynamic>{
      'publicationStatus': publish ? 'published' : 'draft',
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (publish) {
      data['verificationStatus'] = 'verified';
      data['lastVerifiedAt'] = FieldValue.serverTimestamp();
    }

    await _dams.doc(damId).update(data);
  }

  /// Deletes a dam record. Only the Personal Administrator may do this.
  Future<void> deleteDam(String damId) async {
    await _dams.doc(damId).delete();
  }

  List<ManagedDamModel> _mapDocuments(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final dams = snapshot.docs.map(ManagedDamModel.fromFirestore).toList();

    dams.sort(
      (a, b) => a.damName.toLowerCase().compareTo(b.damName.toLowerCase()),
    );

    return dams;
  }

  void _validateDam(ManagedDamModel dam) {
    if (dam.damId.trim().isEmpty) {
      throw ArgumentError('Dam ID is required.');
    }

    if (dam.damName.trim().isEmpty) {
      throw ArgumentError('Dam name is required.');
    }

    if (dam.scopeId.trim().isEmpty) {
      throw ArgumentError('Jurisdiction scope is required.');
    }

    if (dam.dataSource.trim().isEmpty) {
      throw ArgumentError('Data source is required.');
    }

    if (dam.latitude != null && (dam.latitude! < -90 || dam.latitude! > 90)) {
      throw ArgumentError('Invalid latitude.');
    }

    if (dam.longitude != null &&
        (dam.longitude! < -180 || dam.longitude! > 180)) {
      throw ArgumentError('Invalid longitude.');
    }
  }
}
