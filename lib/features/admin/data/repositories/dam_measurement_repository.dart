import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../dams/data/models/dam_measurement_model.dart';

class DamMeasurementRepository {
  final FirebaseFirestore _firestore;

  DamMeasurementRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _measurements =>
      _firestore.collection('dam_measurements');

  /// Watches the measurement history of one dam.
  ///
  /// Officials with a limited jurisdiction must pass [scopeId], because the
  /// Firestore rules only allow queries that are filtered to a scope the
  /// official holds. The Personal Administrator may omit it.
  Stream<List<DamMeasurementModel>> watchMeasurements({
    required String damId,
    String? scopeId,
  }) {
    Query<Map<String, dynamic>> query = _measurements.where(
      'damId',
      isEqualTo: damId,
    );

    if (scopeId != null && scopeId.trim().isNotEmpty) {
      query = query.where('scopeId', isEqualTo: scopeId.trim());
    }

    return query
        .orderBy('measuredAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());

            data['measurementId'] = doc.id;

            final measuredAt = data['measuredAt'];
            if (measuredAt is Timestamp) {
              data['measuredAt'] = measuredAt.toDate().toIso8601String();
            }

            final verifiedAt = data['verifiedAt'];
            if (verifiedAt is Timestamp) {
              data['verifiedAt'] = verifiedAt.toDate().toIso8601String();
            }

            return DamMeasurementModel.fromJson(data);
          }).toList();
        });
  }

  Future<String> addMeasurement({
    required DamMeasurementModel measurement,
    required String scopeId,
    required String recordedBy,
  }) async {
    _validate(measurement);

    if (scopeId.trim().isEmpty) {
      throw ArgumentError('A valid administrative scope is required.');
    }

    if (recordedBy.trim().isEmpty) {
      throw ArgumentError('The official user ID is required.');
    }

    final document = _measurements.doc();

    final data = measurement.toJson();

    data['measurementId'] = document.id;
    data['scopeId'] = scopeId.trim();
    data['recordedBy'] = recordedBy;
    data['verificationStatus'] = 'pending';
    data['publicationStatus'] = 'draft';
    data['verifiedAt'] = null;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();

    await document.set(data);

    return document.id;
  }

  void _validate(DamMeasurementModel measurement) {
    if (measurement.damId.trim().isEmpty) {
      throw ArgumentError('Select a dam before saving.');
    }

    if (measurement.measuredAt.isAfter(DateTime.now())) {
      throw ArgumentError('Measurement date cannot be in the future.');
    }

    final values = <String, double?>{
      'Water level': measurement.waterLevelMeters,
      'Water level (feet)': measurement.waterLevelFeet,
      'Live storage': measurement.liveStorageMcm,
      'Gross storage': measurement.grossStorageMcm,
      'Storage percentage': measurement.storagePercentage,
      'Previous year storage': measurement.previousYearStorageMcm,
      'Previous year storage percentage':
          measurement.previousYearStoragePercentage,
      'Daily rainfall': measurement.dailyRainfallMm,
      'Cumulative rainfall': measurement.cumulativeRainfallMm,
      'Evaporation': measurement.evaporationMm,
      'Inflow': measurement.inflowCusecs,
      'Cumulative inflow': measurement.cumulativeInflowMcm,
      'Cumulative outflow': measurement.cumulativeOutflowMcm,
      'Right canal discharge': measurement.rightCanalDischargeCusecs,
      'Left canal discharge': measurement.leftCanalDischargeCusecs,
      'Hydropower discharge': measurement.hydropowerDischargeCusecs,
      'Spillway discharge': measurement.spillwayDischargeCusecs,
    };

    for (final entry in values.entries) {
      final value = entry.value;

      if (value != null && (!value.isFinite || value < 0)) {
        throw ArgumentError(
          '${entry.key} must be a valid non-negative number.',
        );
      }
    }

    final percentage = measurement.storagePercentage;
    if (percentage != null && percentage > 100) {
      throw ArgumentError('Storage percentage cannot exceed 100.');
    }

    final previousPercentage = measurement.previousYearStoragePercentage;
    if (previousPercentage != null && previousPercentage > 100) {
      throw ArgumentError(
        'Previous year storage percentage cannot exceed 100.',
      );
    }
  }
}
