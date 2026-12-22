import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/admin/data/models/official_account_model.dart';
import 'package:jal_sanchar/features/complaints/data/complaint_repository.dart';

Complaint complaint({
  ComplaintStatus status = ComplaintStatus.submitted,
  int ageDays = 0,
  String? taluka,
  String? city,
  String? gp,
  int? firstLevel,
  String areaType = 'rural',
}) => Complaint(
  id: 'c',
  referenceNumber: 'JSC-TEST0001',
  userId: 'u',
  scopeId: 'Pune',
  locationText: 'Somewhere',
  category: ComplaintCategory.noSupply,
  description: 'No water for days.',
  status: status,
  officialResponse: null,
  createdAt: DateTime(2026, 12, 22).subtract(Duration(days: ageDays)),
  respondedAt: null,
  talukaCode: taluka,
  urbanBodyCode: city,
  gramPanchayatCode: gp,
  firstLevel: firstLevel,
  areaType: areaType,
);

OfficialAccountModel official(String role, {Map<String, String>? area}) =>
    OfficialAccountModel.fromJson('o', {
      'status': 'active',
      'roles': [role],
      'scopeIds': ['Pune'],
      'area': ?area,
    });

void main() {
  final now = DateTime(2026, 12, 22);

  test('Complaints need attention when unopened for 2 days or open for 3', () {
    expect(complaint(ageDays: 1).needsAttention(now), isFalse);
    expect(complaint(ageDays: 2).isUnopened(now), isTrue);
    expect(
      complaint(
        status: ComplaintStatus.inProgress,
        ageDays: 2,
      ).needsAttention(now),
      isFalse,
    );
    expect(
      complaint(status: ComplaintStatus.inProgress, ageDays: 3).isOverdue(now),
      isTrue,
    );
    expect(
      complaint(
        status: ComplaintStatus.resolved,
        ageDays: 30,
      ).needsAttention(now),
      isFalse,
    );
  });

  test('District administrators ignore any area; taluka ones use theirs', () {
    final area = {'type': 'taluka', 'code': '4193', 'name': 'Haveli'};
    expect(
      official('district_administrator', area: area).complaintArea,
      isNull,
    );
    expect(
      official('taluka_administrator', area: area).complaintArea?.code,
      '4193',
    );
    expect(official('taluka_administrator').complaintArea, isNull);
  });

  test('A complaint has a handler only if an official covers its area', () {
    final haveli = official(
      'taluka_administrator',
      area: {'type': 'taluka', 'code': '4193', 'name': 'Haveli'},
    );
    final city = official(
      'municipal_administrator',
      area: {'type': 'urban_body', 'code': '802001', 'name': 'Pune MC'},
    );
    expect(complaintHasHandler(complaint(taluka: '4193'), [haveli]), isTrue);
    expect(
      complaintHasHandler(complaint(taluka: '4190'), [haveli, city]),
      isFalse,
    );
    expect(complaintHasHandler(complaint(city: '802001'), [city]), isTrue);
    expect(
      complaintHasHandler(complaint(taluka: '4190'), [
        official('district_administrator'),
      ]),
      isTrue,
    );
    expect(complaintHasHandler(complaint(taluka: '4190'), []), isFalse);
  });

  group('Complaint levels', () {
    test('Officials are placed at their level', () {
      int? level(String role, [Map<String, String>? area]) =>
          ComplaintLevels.forOfficial(official(role, area: area));
      expect(
        level('gram_panchayat_officer', {
          'type': 'gram_panchayat',
          'code': '1',
          'name': 'Wagholi',
        }),
        ComplaintLevels.local,
      );
      expect(level('gram_panchayat_officer'), isNull);
      expect(
        level('ward_officer', {'type': 'ward', 'code': '12', 'name': 'W12'}),
        ComplaintLevels.local,
      );
      expect(
        level('taluka_administrator', {
          'type': 'taluka',
          'code': '4193',
          'name': 'Haveli',
        }),
        ComplaintLevels.talukaOrCity,
      );
      expect(level('taluka_administrator'), ComplaintLevels.district);
      expect(level('district_administrator'), ComplaintLevels.district);
      expect(level('dam_authority'), isNull);
      expect(
        ComplaintLevels.forOfficial(
          OfficialAccountModel.fromJson('s', {
            'status': 'active',
            'roles': ['state_administrator'],
            'scopeIds': ['*'],
          }),
        ),
        ComplaintLevels.state,
      );
    });

    test('A complaint moves up one office every 3 days', () {
      Complaint aged(int days) => complaint(ageDays: days, firstLevel: 0);
      expect(aged(0).currentLevel(now), ComplaintLevels.local);
      expect(aged(2).currentLevel(now), ComplaintLevels.local);
      expect(aged(3).currentLevel(now), ComplaintLevels.talukaOrCity);
      expect(aged(6).currentLevel(now), ComplaintLevels.district);
      expect(aged(9).currentLevel(now), ComplaintLevels.state);
      expect(aged(40).currentLevel(now), ComplaintLevels.state);
      expect(
        complaint(ageDays: 0, firstLevel: 2).currentLevel(now),
        ComplaintLevels.district,
      );
      expect(
        aged(0).reachesLevelAt(ComplaintLevels.district),
        now.add(const Duration(days: 6)),
      );
      expect(complaint(firstLevel: 2).reachesLevelAt(1), isNull);
      expect(aged(4).escalatedTo(ComplaintLevels.talukaOrCity), isTrue);
      expect(aged(4).escalatedTo(ComplaintLevels.local), isFalse);
    });

    test('Office names follow village or city', () {
      expect(complaint(firstLevel: 0).levelName(0), 'Gram Panchayat');
      expect(
        complaint(firstLevel: 0, areaType: 'urban').levelName(0),
        'Ward office',
      );
      expect(
        complaint(firstLevel: 0, areaType: 'urban').levelName(1),
        'City office',
      );
    });

    test('Handled only once it has reached an official', () {
      final gp = official(
        'gram_panchayat_officer',
        area: {'type': 'gram_panchayat', 'code': '55', 'name': 'Wagholi'},
      );
      final district = official('district_administrator');
      final fresh = complaint(gp: '55', firstLevel: 0);
      expect(complaintHasHandler(fresh, [gp], now), isTrue);
      expect(complaintHasHandler(fresh, [district], now), isFalse);
      expect(
        complaintHasHandler(complaint(gp: '55', firstLevel: 0, ageDays: 6), [
          district,
        ], now),
        isTrue,
      );
    });
  });
}
