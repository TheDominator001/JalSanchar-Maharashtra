import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/admin/data/models/official_account_model.dart';
import 'package:jal_sanchar/features/complaints/data/complaint_repository.dart';

Complaint complaint({
  ComplaintStatus status = ComplaintStatus.submitted,
  int ageDays = 0,
  String? taluka,
  String? city,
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

  test('Complaints need attention when unopened for 2 days or open for 7', () {
    expect(complaint(ageDays: 1).needsAttention(now), isFalse);
    expect(complaint(ageDays: 2).isUnopened(now), isTrue);
    expect(
      complaint(
        status: ComplaintStatus.inProgress,
        ageDays: 6,
      ).needsAttention(now),
      isFalse,
    );
    expect(
      complaint(status: ComplaintStatus.inProgress, ageDays: 7).isOverdue(now),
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
}
