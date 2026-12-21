import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/dam_measurement_model.dart';

class PublishedDamMeasurementService {
  final FirebaseFirestore _firestore;

  PublishedDamMeasurementService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _measurements =>
      _firestore.collection('dam_measurements');

  /// Watches only measurements that are verified and published.
  Stream<List<DamMeasurementModel>> watchPublishedMeasurements({
    required String damId,
  }) {
    if (damId.trim().isEmpty) {
      return Stream.value(<DamMeasurementModel>[]);
    }

    return _measurements
        .where('damId', isEqualTo: damId)
        .where('verificationStatus', isEqualTo: 'verified')
        .where('publicationStatus', isEqualTo: 'published')
        .snapshots()
        .map((snapshot) {
          final measurements = snapshot.docs.map((document) {
            final data = Map<String, dynamic>.from(document.data());

            // Firestore timestamps must be converted before fromJson.
            final measuredAt = data['measuredAt'];
            if (measuredAt is Timestamp) {
              data['measuredAt'] = measuredAt.toDate().toIso8601String();
            }

            final verifiedAt = data['verifiedAt'];
            if (verifiedAt is Timestamp) {
              data['verifiedAt'] = verifiedAt.toDate().toIso8601String();
            }

            // Use the Firestore document ID as the authoritative ID.
            data['measurementId'] = document.id;

            return DamMeasurementModel.fromJson(data);
          }).toList();

          measurements.sort((a, b) {
            return b.measuredAt.compareTo(a.measuredAt);
          });

          return measurements;
        });
  }

  /// Gets the latest published measurement for a dam.
  Future<DamMeasurementModel?> getLatestPublishedMeasurement({
    required String damId,
  }) async {
    final snapshot = await _measurements
        .where('damId', isEqualTo: damId)
        .where('verificationStatus', isEqualTo: 'verified')
        .where('publicationStatus', isEqualTo: 'published')
        .get();

    if (snapshot.docs.isEmpty) return null;

    final measurements = snapshot.docs.map((document) {
      final data = Map<String, dynamic>.from(document.data());

      final measuredAt = data['measuredAt'];
      if (measuredAt is Timestamp) {
        data['measuredAt'] = measuredAt.toDate().toIso8601String();
      }

      final verifiedAt = data['verifiedAt'];
      if (verifiedAt is Timestamp) {
        data['verifiedAt'] = verifiedAt.toDate().toIso8601String();
      }

      data['measurementId'] = document.id;

      return DamMeasurementModel.fromJson(data);
    }).toList();

    measurements.sort((a, b) => b.measuredAt.compareTo(a.measuredAt));

    return measurements.first;
  }
}
