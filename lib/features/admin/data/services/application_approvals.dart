import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/official_account_model.dart';

/// Who approves which official applications, matching firestore.rules:
/// the State Administrator anyone; a district administrator the taluka,
/// municipal, Gram Panchayat and ward officials of the district; a taluka
/// administrator the Gram Panchayat officers of the taluka; a municipal
/// administrator the ward officers of the city.
class ApplicationApprovals {
  static const List<String> districtApproves = [
    'taluka_administrator',
    'municipal_administrator',
    'gram_panchayat_officer',
    'ward_officer',
  ];

  static bool canApprove(OfficialAccountModel a) =>
      _query(FirebaseFirestore.instance, a, probe: true) != null;

  /// Pending applications this official may approve, or null if none.
  static Query<Map<String, dynamic>>? pending(
    OfficialAccountModel account, {
    FirebaseFirestore? firestore,
  }) => _query(firestore ?? FirebaseFirestore.instance, account);

  static Query<Map<String, dynamic>>? _query(
    FirebaseFirestore firestore,
    OfficialAccountModel a, {
    bool probe = false,
  }) {
    if (!a.isActive || a.isPersonalAdministrator) return null;
    if (!probe && a.isStateAdministrator) {
      return firestore
          .collection('official_applications')
          .where('status', isEqualTo: 'pending');
    }
    if (a.isStateAdministrator) {
      return firestore.collection('official_applications');
    }
    final district = a.workingDistrict;
    if (district == null) return null;
    final base = firestore
        .collection('official_applications')
        .where('status', isEqualTo: 'pending')
        .where('scopeId', isEqualTo: district);
    if (a.roles.contains(AdminRole.districtAdministrator)) {
      return base.where('requestedRole', whereIn: districtApproves);
    }
    final area = a.complaintArea;
    if (area == null) return null;
    if (a.roles.contains(AdminRole.talukaAdministrator) &&
        area.type == OfficialArea.taluka) {
      return base
          .where('requestedRole', isEqualTo: 'gram_panchayat_officer')
          .where('parentAreaCode', isEqualTo: area.code);
    }
    if (a.roles.contains(AdminRole.municipalAdministrator) &&
        area.type == OfficialArea.urbanBody) {
      return base
          .where('requestedRole', isEqualTo: 'ward_officer')
          .where('parentAreaCode', isEqualTo: area.code);
    }
    return null;
  }
}
