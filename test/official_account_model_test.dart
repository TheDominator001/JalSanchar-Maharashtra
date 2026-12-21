import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/features/admin/data/models/official_account_model.dart';

OfficialAccountModel _account(List<String> roles, List<String> scopes) {
  return OfficialAccountModel.fromJson('uid-1', {
    'displayName': 'Test official',
    'status': 'active',
    'roles': roles,
    'scopeIds': scopes,
  });
}

void main() {
  const damSections = [
    AdminSection.dams,
    AdminSection.measurements,
    AdminSection.schedules,
  ];

  group('State Administrator', () {
    final account = _account(['state_administrator'], ['*']);

    test('cannot open Dam Management, Water Schedule or Dam Measurements', () {
      for (final section in damSections) {
        expect(account.canAccess(section), isFalse, reason: section.label);
      }
    });

    test('keeps official accounts, announcements and audit history', () {
      expect(account.canAccess(AdminSection.officialAccounts), isTrue);
      expect(account.canAccess(AdminSection.announcements), isTrue);
      expect(account.canAccess(AdminSection.auditHistory), isTrue);
    });

    test('is not a Personal Administrator', () {
      expect(account.isPersonalAdministrator, isFalse);
    });
  });

  group('Personal Administrator', () {
    final account = _account(['personal_administrator'], ['*']);

    test('can open the three dam sections state-wide', () {
      for (final section in damSections) {
        expect(account.canAccess(section), isTrue, reason: section.label);
        expect(account.canAccessSectionScope(section, 'Pune'), isTrue);
      }
    });

    test('can view audit history', () {
      expect(account.canAccess(AdminSection.auditHistory), isTrue);
    });

    test('cannot open State Administrator sections', () {
      expect(account.canAccess(AdminSection.officialAccounts), isFalse);
      expect(account.canAccess(AdminSection.tankers), isFalse);
      expect(account.canAccess(AdminSection.reports), isFalse);
      expect(account.canAccess(AdminSection.submissions), isFalse);
      expect(account.canAccess(AdminSection.announcements), isFalse);
      expect(account.canAccess(AdminSection.complaints), isFalse);
    });
  });

  test('an account holding both administrator roles gets no dam access', () {
    final account = _account(
      ['state_administrator', 'personal_administrator'],
      ['*'],
    );

    expect(account.isPersonalAdministrator, isFalse);
    for (final section in damSections) {
      expect(account.canAccess(section), isFalse, reason: section.label);
    }
  });

  test('reserved roles cannot be offered in the application workflow', () {
    expect(
      OfficialAccountModel.reservedRoles,
      containsAll([
        AdminRole.stateAdministrator,
        AdminRole.personalAdministrator,
      ]),
    );
  });

  test('a district official stays limited to their own scope', () {
    final account = _account(['dam_authority'], ['Pune']);

    expect(account.canAccessSectionScope(AdminSection.dams, 'Pune'), isTrue);
    expect(account.canAccessSectionScope(AdminSection.dams, 'Nashik'), isFalse);
  });
}
