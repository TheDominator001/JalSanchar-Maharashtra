import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/admin/data/models/official_account_model.dart';
import 'package:jal_sanchar/features/complaints/data/complaint_repository.dart';
import 'package:jal_sanchar/features/reports/data/report_summary.dart';
import 'package:jal_sanchar/features/tankers/data/models/tanker_models.dart';

OfficialAccountModel _account(List<String> roles, List<String> scopes) =>
    OfficialAccountModel.fromJson('u', {
      'displayName': 'Test',
      'status': 'active',
      'roles': roles,
      'scopeIds': scopes,
    });

void main() {
  group('Input normalisation', () {
    test('Indian mobile numbers', () {
      expect(normaliseIndianMobile('98765 43210'), '+919876543210');
      expect(normaliseIndianMobile('+91 98765-43210'), '+919876543210');
      expect(normaliseIndianMobile('09876543210'), '+919876543210');
      expect(normaliseIndianMobile('12345'), isNull);
      expect(normaliseIndianMobile('5876543210'), isNull);
    });

    test('vehicle registration numbers', () {
      expect(normaliseRegistrationNumber('mh 12 ab 1234'), 'MH12AB1234');
      expect(normaliseRegistrationNumber('MH-14-1234'), 'MH141234');
      expect(normaliseRegistrationNumber('M12AB1234'), isNull);
    });
  });

  test('complaint reference numbers are unambiguous and unique', () {
    final refs = List.generate(200, (_) => ComplaintRepository.newReference());
    for (final ref in refs) {
      expect(ref, matches(RegExp(r'^JSC-[A-HJ-NP-Z2-9]{8}$')));
    }
    expect(refs.toSet().length, refs.length);
  });

  group('Admin section access', () {
    test('State Administrator manages tankers, complaints and accounts', () {
      final a = _account(['state_administrator'], ['*']);
      for (final s in [
        AdminSection.tankers,
        AdminSection.complaints,
        AdminSection.reports,
        AdminSection.submissions,
        AdminSection.officialAccounts,
        AdminSection.auditHistory,
      ]) {
        expect(a.canAccess(s), isTrue, reason: s.label);
      }
      expect(a.workingDistrict, isNull);
    });

    test('a district administrator works in one district', () {
      final a = _account(['district_administrator'], ['Pune']);
      expect(a.canAccess(AdminSection.tankers), isTrue);
      expect(a.canAccess(AdminSection.submissions), isTrue);
      expect(a.canAccess(AdminSection.officialAccounts), isFalse);
      expect(a.workingDistrict, 'Pune');
    });

    test('a data entry officer cannot manage tankers', () {
      final a = _account(['data_entry_officer'], ['Pune']);
      expect(a.canAccess(AdminSection.tankers), isFalse);
      expect(a.canAccess(AdminSection.reports), isFalse);
    });
  });

  test('report summary counts requests, deliveries and complaints', () {
    final start = Timestamp.fromDate(DateTime(2026, 12, 1, 8));
    final end = Timestamp.fromDate(DateTime(2026, 12, 1, 12));
    final r = ReportSummary.compute(
      requests: [
        {'status': 'submitted', 'scopeId': 'Pune'},
        {'status': 'assigned', 'scopeId': 'Pune'},
        {
          'status': 'delivered',
          'scopeId': 'Pune',
          'quantityLitres': 5000,
          'createdAt': start,
          'deliveredAt': end,
        },
        {'status': 'cancelled', 'scopeId': 'Nashik'},
      ],
      complaints: [
        {'status': 'submitted', 'scopeId': 'Nashik', 'category': 'leakage'},
        {'status': 'resolved', 'scopeId': 'Pune', 'category': 'leakage'},
      ],
      operators: [
        {'operatorType': 'government', 'verificationStatus': 'verified'},
        {'operatorType': 'private', 'verificationStatus': 'pending'},
      ],
      tankers: [
        {'status': 'active'},
        {'status': 'inactive'},
      ],
    );
    expect(r.requestsTotal, 4);
    expect(r.requestsOpen, 2);
    expect(r.requestsDelivered, 1);
    expect(r.requestsClosedOther, 1);
    expect(r.litresDelivered, 5000);
    expect(r.averageDeliveryHours, 4);
    expect(r.complaintsOpen, 1);
    expect(r.complaintsResolved, 1);
    expect(r.complaintsByCategory['Leakage or pipe burst'], 2);
    expect(r.operatorsGovernment, 1);
    expect(r.operatorsPending, 1);
    expect(r.tankersActive, 1);
    expect(r.byDistrict.first.district, 'Pune');
  });
}
