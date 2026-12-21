import '../../complaints/data/complaint_repository.dart';

class DistrictRow {
  final String district;
  final int approvedSellers;
  final int openComplaints;

  const DistrictRow(this.district, this.approvedSellers, this.openComplaints);
}

/// Statistics computed from raw Firestore records. Kept free of Flutter so
/// it can be unit tested.
class ReportSummary {
  final int complaintsTotal;
  final int complaintsOpen;
  final int complaintsResolved;
  final Map<String, int> complaintsByCategory;
  final int operatorsGovernment;
  final int operatorsPrivateVerified;
  final int operatorsPending;
  final int operatorsSuspended;
  final int tankersActive;
  final int tankerCapacityLitres;
  final List<DistrictRow> byDistrict;
  final bool truncated;

  const ReportSummary({
    required this.complaintsTotal,
    required this.complaintsOpen,
    required this.complaintsResolved,
    required this.complaintsByCategory,
    required this.operatorsGovernment,
    required this.operatorsPrivateVerified,
    required this.operatorsPending,
    required this.operatorsSuspended,
    required this.tankersActive,
    required this.tankerCapacityLitres,
    required this.byDistrict,
    required this.truncated,
  });

  factory ReportSummary.compute({
    required List<Map<String, dynamic>> complaints,
    required List<Map<String, dynamic>> operators,
    required List<Map<String, dynamic>> tankers,
    bool truncated = false,
  }) {
    const openComplaint = {'submitted', 'in_progress'};

    final complaintsOpenByDistrict = <String, int>{};
    final byCategory = <String, int>{};
    var resolved = 0;
    for (final c in complaints) {
      final status = c['status'];
      if (status == 'resolved') resolved++;
      if (openComplaint.contains(status)) {
        final d = c['scopeId']?.toString() ?? '';
        complaintsOpenByDistrict[d] = (complaintsOpenByDistrict[d] ?? 0) + 1;
      }
      final label = ComplaintCategory.fromCode(c['category']).label;
      byCategory[label] = (byCategory[label] ?? 0) + 1;
    }

    final sellersByDistrict = <String, int>{};
    for (final o in operators) {
      if (o['verificationStatus'] == 'verified') {
        final d = o['scopeId']?.toString() ?? '';
        sellersByDistrict[d] = (sellersByDistrict[d] ?? 0) + 1;
      }
    }

    var capacity = 0;
    var active = 0;
    for (final t in tankers) {
      if (t['status'] == 'active') {
        active++;
        final c = t['capacityLitres'];
        if (c is num) capacity += c.toInt();
      }
    }

    final districts = {
      ...sellersByDistrict.keys,
      ...complaintsOpenByDistrict.keys,
    }..remove('');
    final rows =
        districts
            .map(
              (d) => DistrictRow(
                d,
                sellersByDistrict[d] ?? 0,
                complaintsOpenByDistrict[d] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => a.district.compareTo(b.district));

    int countOperators(String type, String status) => operators
        .where(
          (o) => o['operatorType'] == type && o['verificationStatus'] == status,
        )
        .length;

    return ReportSummary(
      complaintsTotal: complaints.length,
      complaintsOpen: complaintsOpenByDistrict.values.fold(0, (a, b) => a + b),
      complaintsResolved: resolved,
      complaintsByCategory: Map.fromEntries(
        byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      ),
      operatorsGovernment: countOperators('government', 'verified'),
      operatorsPrivateVerified: countOperators('private', 'verified'),
      operatorsPending: operators
          .where((o) => o['verificationStatus'] == 'pending')
          .length,
      operatorsSuspended: operators
          .where((o) => o['verificationStatus'] == 'suspended')
          .length,
      tankersActive: active,
      tankerCapacityLitres: capacity,
      byDistrict: rows,
      truncated: truncated,
    );
  }
}
