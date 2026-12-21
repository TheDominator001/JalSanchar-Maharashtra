import 'package:cloud_firestore/cloud_firestore.dart';

import '../../complaints/data/complaint_repository.dart';

class DistrictRow {
  final String district;
  final int openRequests;
  final int openComplaints;

  const DistrictRow(this.district, this.openRequests, this.openComplaints);
}

/// Statistics computed from raw Firestore records. Kept free of Flutter so
/// it can be unit tested.
class ReportSummary {
  final int requestsTotal;
  final int requestsOpen;
  final int requestsDelivered;
  final int requestsClosedOther;
  final int litresDelivered;
  final double? averageDeliveryHours;
  final int complaintsTotal;
  final int complaintsOpen;
  final int complaintsResolved;
  final Map<String, int> complaintsByCategory;
  final int operatorsGovernment;
  final int operatorsPrivateVerified;
  final int operatorsPending;
  final int tankersActive;
  final List<DistrictRow> byDistrict;
  final bool truncated;

  const ReportSummary({
    required this.requestsTotal,
    required this.requestsOpen,
    required this.requestsDelivered,
    required this.requestsClosedOther,
    required this.litresDelivered,
    required this.averageDeliveryHours,
    required this.complaintsTotal,
    required this.complaintsOpen,
    required this.complaintsResolved,
    required this.complaintsByCategory,
    required this.operatorsGovernment,
    required this.operatorsPrivateVerified,
    required this.operatorsPending,
    required this.tankersActive,
    required this.byDistrict,
    required this.truncated,
  });

  static DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

  factory ReportSummary.compute({
    required List<Map<String, dynamic>> requests,
    required List<Map<String, dynamic>> complaints,
    required List<Map<String, dynamic>> operators,
    required List<Map<String, dynamic>> tankers,
    bool truncated = false,
  }) {
    const openRequest = {'submitted', 'assigned', 'in_transit'};
    const openComplaint = {'submitted', 'in_progress'};

    var delivered = 0;
    var litres = 0;
    var deliveryHours = 0.0;
    var timed = 0;
    final openByDistrict = <String, int>{};
    for (final r in requests) {
      final status = r['status'];
      if (status == 'delivered') {
        delivered++;
        final q = r['quantityLitres'];
        if (q is num) litres += q.toInt();
        final created = _date(r['createdAt']);
        final done = _date(r['deliveredAt']);
        if (created != null && done != null && done.isAfter(created)) {
          deliveryHours += done.difference(created).inMinutes / 60;
          timed++;
        }
      }
      if (openRequest.contains(status)) {
        final d = r['scopeId']?.toString() ?? '';
        openByDistrict[d] = (openByDistrict[d] ?? 0) + 1;
      }
    }
    final open = openByDistrict.values.fold(0, (a, b) => a + b);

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
    final complaintsOpen = complaintsOpenByDistrict.values.fold(
      0,
      (a, b) => a + b,
    );

    final districts = {...openByDistrict.keys, ...complaintsOpenByDistrict.keys}
      ..remove('');
    final rows =
        districts
            .map(
              (d) => DistrictRow(
                d,
                openByDistrict[d] ?? 0,
                complaintsOpenByDistrict[d] ?? 0,
              ),
            )
            .toList()
          ..sort(
            (a, b) => (b.openRequests + b.openComplaints).compareTo(
              a.openRequests + a.openComplaints,
            ),
          );

    final sortedCategories = Map.fromEntries(
      byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );

    return ReportSummary(
      requestsTotal: requests.length,
      requestsOpen: open,
      requestsDelivered: delivered,
      requestsClosedOther: requests.length - open - delivered,
      litresDelivered: litres,
      averageDeliveryHours: timed == 0 ? null : deliveryHours / timed,
      complaintsTotal: complaints.length,
      complaintsOpen: complaintsOpen,
      complaintsResolved: resolved,
      complaintsByCategory: sortedCategories,
      operatorsGovernment: operators
          .where(
            (o) =>
                o['operatorType'] == 'government' &&
                o['verificationStatus'] == 'verified',
          )
          .length,
      operatorsPrivateVerified: operators
          .where(
            (o) =>
                o['operatorType'] == 'private' &&
                o['verificationStatus'] == 'verified',
          )
          .length,
      operatorsPending: operators
          .where((o) => o['verificationStatus'] == 'pending')
          .length,
      tankersActive: tankers.where((t) => t['status'] == 'active').length,
      byDistrict: rows,
      truncated: truncated,
    );
  }
}
