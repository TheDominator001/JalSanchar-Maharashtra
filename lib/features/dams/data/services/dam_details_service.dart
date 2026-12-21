
import '../../../nearby_dams/data/models/dam_model.dart';
import '../../../nearby_dams/data/repositories/dam_repository.dart';

import '../models/dam_measurement_model.dart';
import '../repositories/dam_measurement_repository.dart';

class DamDetailsData {
  final DamModel dam;
  final List<DamMeasurementModel> measurementRecords;

  const DamDetailsData({
    required this.dam,
    required this.measurementRecords,
  });

  /// Readings safe to show as official information. The raw records remain
  /// separate so pending or rejected readings cannot be displayed as facts.
  List<DamMeasurementModel> get measurements => measurementRecords
      .where((measurement) => measurement.isVerified)
      .toList(growable: false);

  int get unverifiedMeasurementCount =>
      measurementRecords.length - measurements.length;

  DamMeasurementModel? get latestMeasurement {
    if (measurements.isEmpty) return null;
    return measurements.first;
  }

  bool get hasMeasurements => measurements.isNotEmpty;
}

class DamDetailsService {
  final DamRepository _damRepository;
  final DamMeasurementRepository _measurementRepository;

  DamDetailsService({
    DamRepository? damRepository,
    DamMeasurementRepository? measurementRepository,
  })  : _damRepository = damRepository ?? DamRepository(),
        _measurementRepository =
            measurementRepository ?? DamMeasurementRepository();

  Future<DamDetailsData?> getDamDetails(String damId) async {
    final dams = await _damRepository.getAllDams();

    DamModel? selectedDam;

    for (final dam in dams) {
      if (dam.damId == damId) {
        selectedDam = dam;
        break;
      }
    }

    if (selectedDam == null) {
      return null;
    }

    final measurements =
        await _measurementRepository.getMeasurementsForDam(damId);

    return DamDetailsData(
      dam: selectedDam,
      measurementRecords: measurements,
    );
  }
}
