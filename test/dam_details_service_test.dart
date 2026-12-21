import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/dams/data/models/dam_measurement_model.dart';
import 'package:jal_sanchar/features/dams/data/repositories/dam_measurement_repository.dart';
import 'package:jal_sanchar/features/dams/data/services/dam_details_service.dart';
import 'package:jal_sanchar/features/nearby_dams/data/models/dam_model.dart';
import 'package:jal_sanchar/features/nearby_dams/data/repositories/dam_repository.dart';

void main() {
  const dam = DamModel(
    damId: 'dam-1',
    damName: 'Test Dam',
    dataSource: 'Official directory',
    verificationStatus: 'Verified',
  );

  DamMeasurementModel measurement({
    required String id,
    required String status,
  }) {
    return DamMeasurementModel(
      measurementId: id,
      damId: dam.damId,
      measuredAt: DateTime(2026, 1, 1),
      dataSource: 'Test source',
      verificationStatus: status,
    );
  }

  test('keeps unverified readings out of citizen-facing measurements', () {
    final details = DamDetailsData(
      dam: dam,
      measurementRecords: [
        measurement(id: 'pending', status: 'Pending'),
        measurement(id: 'verified', status: 'Verified'),
      ],
    );

    expect(details.hasMeasurements, isTrue);
    expect(details.measurements.single.measurementId, 'verified');
    expect(details.unverifiedMeasurementCount, 1);
  });

  test('reports unavailable when no verified measurement exists', () async {
    final service = DamDetailsService(
      damRepository: _DamRepositoryStub([dam]),
      measurementRepository: _MeasurementRepositoryStub([
        measurement(id: 'pending', status: 'Pending'),
      ]),
    );

    final details = await service.getDamDetails(dam.damId);

    expect(details, isNotNull);
    expect(details!.hasMeasurements, isFalse);
    expect(details.unverifiedMeasurementCount, 1);
  });

  test('returns null when the requested dam is absent from master data', () async {
    final service = DamDetailsService(
      damRepository: _DamRepositoryStub(const []),
      measurementRepository: _MeasurementRepositoryStub(const []),
    );

    expect(await service.getDamDetails('missing'), isNull);
  });
}

class _DamRepositoryStub extends DamRepository {
  final List<DamModel> dams;

  _DamRepositoryStub(this.dams);

  @override
  Future<List<DamModel>> getAllDams() async => dams;
}

class _MeasurementRepositoryStub extends DamMeasurementRepository {
  final List<DamMeasurementModel> records;

  _MeasurementRepositoryStub(this.records);

  @override
  Future<List<DamMeasurementModel>> getMeasurementsForDam(String damId) async {
    return records.where((record) => record.damId == damId).toList();
  }
}
