import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/official_account_model.dart';

/// Keeps `area_officials` in step with the active officials who have a
/// Gram Panchayat, ward, taluka or city. A new complaint reads it to find
/// the lowest office of its area that has an official, and the Firestore
/// rules check the complaint's starting level against it.
///
/// Only the State Administrator can write it.
class AreaOfficialsIndex {
  final FirebaseFirestore _firestore;

  AreaOfficialsIndex({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _index =>
      _firestore.collection('area_officials');

  /// Which officials each area has, from the given accounts.
  static Map<String, List<String>> build(
    Iterable<OfficialAccountModel> officials,
  ) {
    final map = <String, List<String>>{};
    for (final o in officials) {
      final area = o.complaintArea;
      if (!o.isActive || area == null) continue;
      (map[area.indexKey] ??= []).add(o.uid);
    }
    for (final list in map.values) {
      list.sort();
    }
    return map;
  }

  /// Rebuilds the index from every official account. Areas that no
  /// longer have an official are emptied, not deleted.
  Future<void> rebuild(String updatedBy) async {
    final accounts = await _firestore.collection('official_accounts').get();
    final wanted = build(
      accounts.docs.map((d) => OfficialAccountModel.fromJson(d.id, d.data())),
    );
    final existing = await _index.get();
    final batch = _firestore.batch();
    var writes = 0;
    void put(String key, List<String> uids) {
      batch.set(_index.doc(key), {
        'uids': uids,
        'updatedBy': updatedBy,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      writes++;
    }

    for (final doc in existing.docs) {
      final now = List<String>.from(doc.data()['uids'] as List? ?? const [])
        ..sort();
      final next = wanted[doc.id] ?? const <String>[];
      if (now.join(',') != next.join(',')) put(doc.id, next);
    }
    for (final entry in wanted.entries) {
      if (!existing.docs.any((d) => d.id == entry.key)) {
        put(entry.key, entry.value);
      }
    }
    if (writes > 0) await batch.commit();
  }
}
