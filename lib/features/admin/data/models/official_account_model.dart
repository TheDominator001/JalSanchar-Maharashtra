enum AdminRole {
  stateAdministrator('state_administrator', 'State Administrator'),
  personalAdministrator('personal_administrator', 'Personal Administrator'),
  districtAdministrator('district_administrator', 'District Administrator'),
  municipalAdministrator('municipal_administrator', 'Municipal Administrator'),
  talukaAdministrator('taluka_administrator', 'Taluka Administrator'),
  gramPanchayatOfficer('gram_panchayat_officer', 'Gram Panchayat Officer'),
  wardOfficer('ward_officer', 'Ward Officer'),
  damAuthority('dam_authority', 'Dam Authority'),
  dataEntryOfficer('data_entry_officer', 'Data Entry Officer'),
  approvingOfficer('approving_officer', 'Approving Officer');

  final String code;
  final String label;

  const AdminRole(this.code, this.label);

  static AdminRole? fromCode(String value) {
    final normalized = value.trim().toLowerCase();

    for (final role in AdminRole.values) {
      if (role.code == normalized) return role;
    }

    return switch (normalized) {
      'super_admin' || 'state_admin' => AdminRole.stateAdministrator,
      'publisher' => AdminRole.approvingOfficer,
      'measurement_editor' => AdminRole.dataEntryOfficer,
      _ => null,
    };
  }
}

enum AdminSection {
  dashboard('Dashboard'),
  dams('Dam Management'),
  measurements('Dam Measurements'),
  schedules('Water Supply Schedules'),
  announcements('Announcements'),
  complaints('Complaints'),
  officialAccounts('Official Accounts'),
  auditHistory('Audit History'),
  tankers('Tanker Management'),
  reports('Reports and Statistics'),
  submissions('Videos and Feedback');

  final String label;

  const AdminSection(this.label);
}

/// A taluka or city (urban local body) inside an official's district,
/// identified by its LGD code. Complaints from that area go to them.
class OfficialArea {
  final String type;
  final String code;
  final String name;

  const OfficialArea({
    required this.type,
    required this.code,
    required this.name,
  });

  static const String taluka = 'taluka';
  static const String urbanBody = 'urban_body';
  static const String gramPanchayat = 'gram_panchayat';
  static const String ward = 'ward';
  static const List<String> types = [taluka, urbanBody, gramPanchayat, ward];

  bool get isTaluka => type == taluka;

  /// Document id in `area_officials`, e.g. `gram_panchayat_123456`.
  String get indexKey => '${type}_$code';

  static OfficialArea? fromJson(Object? json) {
    if (json is! Map) return null;
    final type = json['type']?.toString();
    final code = json['code']?.toString();
    if (!types.contains(type) || code == null) return null;
    return OfficialArea(
      type: type!,
      code: code,
      name: json['name']?.toString() ?? code,
    );
  }

  Map<String, dynamic> toJson() => {'type': type, 'code': code, 'name': name};
}

class OfficialAccountModel {
  final String uid;
  final String displayName;
  final String? designation;
  final String status;
  final Set<AdminRole> roles;
  final Set<String> scopeIds;

  /// Taluka or city for taluka and municipal administrators. Null means
  /// the whole district.
  final OfficialArea? area;

  const OfficialAccountModel({
    required this.uid,
    required this.displayName,
    required this.designation,
    required this.status,
    required this.roles,
    required this.scopeIds,
    this.area,
  });

  factory OfficialAccountModel.fromJson(String uid, Map<String, dynamic> json) {
    final roleValues = json['roles'];

    final roles = roleValues is Iterable
        ? roleValues
              .map((value) => AdminRole.fromCode(value.toString()))
              .whereType<AdminRole>()
              .toSet()
        : <AdminRole>{};

    final scopeValues = json['scopeIds'];

    final scopeIds = scopeValues is Iterable
        ? scopeValues
              .map((value) => value.toString().trim())
              .where((value) => value.isNotEmpty)
              .toSet()
        : <String>{};

    return OfficialAccountModel(
      uid: uid,
      displayName: json['displayName']?.toString().trim().isNotEmpty == true
          ? json['displayName'].toString().trim()
          : 'Authorized official',
      designation: json['designation']?.toString(),
      status: json['status']?.toString() ?? '',
      roles: roles,
      scopeIds: scopeIds,
      area: OfficialArea.fromJson(json['area']),
    );
  }

  bool get isActive => status.trim().toLowerCase() == 'active';

  /// The taluka or city whose complaints this official handles, or null
  /// for the whole district. District administrators always have the
  /// whole district, matching the Firestore rules.
  OfficialArea? get complaintArea =>
      roles.contains(AdminRole.districtAdministrator) ? null : area;

  bool get hasOfficialRole => roles.isNotEmpty;

  bool get isStateAdministrator => roles.contains(AdminRole.stateAdministrator);

  /// The designated account that owns Dam Management, Water Schedule and
  /// Dam Measurements. An account holding both administrator roles is not
  /// treated as a Personal Administrator, matching the Firestore rules.
  bool get isPersonalAdministrator =>
      roles.contains(AdminRole.personalAdministrator) && !isStateAdministrator;

  /// Administrator roles that are assigned outside the in-app application
  /// workflow (Firebase console or Admin SDK only).
  static const Set<AdminRole> reservedRoles = {
    AdminRole.stateAdministrator,
    AdminRole.personalAdministrator,
  };

  /// Sections reserved for the Personal Administrator. The State
  /// Administrator must not access them.
  static const Set<AdminSection> personalAdministratorSections = {
    AdminSection.dams,
    AdminSection.measurements,
    AdminSection.schedules,
  };

  bool get hasGlobalScope => scopeIds.contains('*');

  /// The single district a scoped official works in, or null for the
  /// state-wide administrators.
  String? get workingDistrict {
    if (isStateAdministrator || isPersonalAdministrator || hasGlobalScope) {
      return null;
    }
    return scopeIds.isEmpty ? null : scopeIds.first;
  }

  String get primaryRoleLabel =>
      roles.isEmpty ? 'No assigned role' : roles.first.label;

  // Checks whether the official can open a particular module.
  bool canAccess(AdminSection section) {
    if (!isActive || !hasOfficialRole) return false;

    if (isStateAdministrator) {
      return !personalAdministratorSections.contains(section);
    }

    if (isPersonalAdministrator) {
      return section == AdminSection.dashboard ||
          section == AdminSection.auditHistory ||
          personalAdministratorSections.contains(section);
    }

    return switch (section) {
      AdminSection.dashboard => true,

      AdminSection.dams =>
        roles.contains(AdminRole.districtAdministrator) ||
            roles.contains(AdminRole.talukaAdministrator) ||
            roles.contains(AdminRole.damAuthority) ||
            roles.contains(AdminRole.dataEntryOfficer) ||
            roles.contains(AdminRole.approvingOfficer),

      AdminSection.measurements =>
        roles.contains(AdminRole.damAuthority) ||
            roles.contains(AdminRole.dataEntryOfficer) ||
            roles.contains(AdminRole.approvingOfficer),

      AdminSection.schedules =>
        roles.contains(AdminRole.districtAdministrator) ||
            roles.contains(AdminRole.municipalAdministrator) ||
            roles.contains(AdminRole.talukaAdministrator) ||
            roles.contains(AdminRole.dataEntryOfficer) ||
            roles.contains(AdminRole.approvingOfficer),

      AdminSection.announcements =>
        roles.contains(AdminRole.districtAdministrator) ||
            roles.contains(AdminRole.municipalAdministrator) ||
            roles.contains(AdminRole.talukaAdministrator) ||
            roles.contains(AdminRole.dataEntryOfficer) ||
            roles.contains(AdminRole.approvingOfficer),

      AdminSection.complaints =>
        roles.contains(AdminRole.districtAdministrator) ||
            roles.contains(AdminRole.municipalAdministrator) ||
            roles.contains(AdminRole.talukaAdministrator) ||
            roles.contains(AdminRole.gramPanchayatOfficer) ||
            roles.contains(AdminRole.wardOfficer),

      AdminSection.tankers || AdminSection.reports =>
        roles.contains(AdminRole.districtAdministrator) ||
            roles.contains(AdminRole.municipalAdministrator) ||
            roles.contains(AdminRole.talukaAdministrator),

      AdminSection.submissions => roles.contains(
        AdminRole.districtAdministrator,
      ),

      AdminSection.officialAccounts || AdminSection.auditHistory => false,
    };
  }

  // Checks whether the official can access data belonging to a scope.
  bool canAccessScope(String scopeId) {
    if (!isActive || !hasOfficialRole) return false;

    if (isStateAdministrator || isPersonalAdministrator) return true;

    final normalizedScope = scopeId.trim();

    if (normalizedScope.isEmpty) return false;

    return hasGlobalScope || scopeIds.contains(normalizedScope);
  }

  // Both module permission and scope permission are required.
  bool canAccessSectionScope(AdminSection section, String scopeId) {
    return canAccess(section) && canAccessScope(scopeId);
  }
}
