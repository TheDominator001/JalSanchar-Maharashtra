import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/core/scope/district_scope.dart';
import 'package:jal_sanchar/core/services/maharashtra_location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled LGD districts map to the 36 canonical districts', () async {
    final districts = await MaharashtraLocationService.getDistricts();
    expect(districts, hasLength(36));
    final scopes = districts
        .map((d) => DistrictScope.fromName(d.nameEnglish))
        .toSet();
    expect(scopes, containsAll(DistrictScope.districts));
  });

  test('a rural village resolves to its Gram Panchayat', () async {
    final districts = await MaharashtraLocationService.getDistricts();
    final pune = districts.firstWhere((d) => d.nameEnglish == 'Pune');
    final talukas = await MaharashtraLocationService.getTalukas(pune.code);
    expect(talukas.map((t) => t.nameEnglish), contains('Haveli'));

    final haveli = talukas.firstWhere((t) => t.nameEnglish == 'Haveli');
    final villages = await MaharashtraLocationService.getVillages(
      districtCode: pune.code,
      talukaCode: haveli.code,
    );
    expect(villages.length, greaterThan(50));

    final gps = await MaharashtraLocationService.getGramPanchayats(
      districtCode: pune.code,
      talukaCode: haveli.code,
      villageCode: villages.first.code,
    );
    expect(gps, hasLength(1));
    expect(gps.first.nameEnglish, isNotEmpty);
  });

  test('urban bodies list suggestions for the district first', () async {
    final districts = await MaharashtraLocationService.getDistricts();
    final amravati = districts.firstWhere((d) => d.nameEnglish == 'Amravati');
    final bodies = await MaharashtraLocationService.getUrbanLocalBodies(
      districtCode: amravati.code,
    );
    expect(bodies.length, greaterThan(400));
    final firstNames = bodies.take(15).map((b) => b.nameEnglish).join(' | ');
    expect(firstNames, contains('Achalpur'));
  });

  test('wards are listed for an urban body', () async {
    final bodies = await MaharashtraLocationService.getUrbanLocalBodies(
      districtCode: '0',
    );
    var found = false;
    for (final body in bodies.take(40)) {
      final wards = await MaharashtraLocationService.getWards(body.code);
      if (wards.isNotEmpty) {
        expect(wards.first.nameEnglish, startsWith('Ward '));
        found = true;
        break;
      }
    }
    expect(found, isTrue);
  });
}
