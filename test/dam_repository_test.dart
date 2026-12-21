import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/nearby_dams/data/models/dam_model.dart';
import 'package:jal_sanchar/features/nearby_dams/data/repositories/dam_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const bundled = [
    DamModel(
      damId: 'dam-1',
      damName: 'Bundled name',
      dataSource: 'NWIC',
      verificationStatus: 'Source-listed; pending verification',
    ),
    DamModel(
      damId: 'dam-2',
      damName: 'Untouched dam',
      dataSource: 'NWIC',
      verificationStatus: 'Source-listed; pending verification',
    ),
  ];

  test('a published Firestore record replaces the bundled entry', () {
    final merged = DamRepository.mergePublished(bundled, [
      {
        'damId': 'dam-1',
        'damName': 'Verified name',
        'dataSource': 'Water Resources Department',
        'verificationStatus': 'verified',
        'district': 'Pune',
      },
    ]);

    final dam = merged.firstWhere((item) => item.damId == 'dam-1');
    expect(merged.length, 2);
    expect(dam.damName, 'Verified name');
    expect(dam.verificationStatus, 'verified');
    expect(dam.district, 'Pune');
  });

  test('a published dam that is only in Firestore is added', () {
    final merged = DamRepository.mergePublished(bundled, [
      {
        'damId': 'dam-new',
        'damName': 'New dam',
        'dataSource': 'Water Resources Department',
        'verificationStatus': 'verified',
      },
    ]);

    expect(merged.map((dam) => dam.damId), contains('dam-new'));
    expect(merged.length, 3);
  });

  test('records without an ID or name are ignored', () {
    final merged = DamRepository.mergePublished(bundled, [
      {'damId': '', 'damName': 'No ID'},
      {'damId': 'dam-x', 'damName': ''},
    ]);

    expect(merged.length, 2);
  });

  test('the bundled list is used when Firestore cannot be reached', () async {
    final repository = DamRepository(
      publishedDamLoader: () async => throw Exception('offline'),
    );

    final dams = await repository.getAllDams();

    expect(dams, isNotEmpty);
  });
}
