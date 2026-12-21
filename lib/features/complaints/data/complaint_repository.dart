import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../admin/data/services/audited_write_service.dart';

enum ComplaintCategory {
  noSupply('no_supply', 'No water supply'),
  lowPressure('low_pressure', 'Low pressure'),
  waterQuality('water_quality', 'Water quality'),
  leakage('leakage', 'Leakage or pipe burst'),
  tankerDelay('tanker_delay', 'Tanker delay'),
  billing('billing', 'Billing'),
  other('other', 'Other');

  final String code;
  final String label;
  const ComplaintCategory(this.code, this.label);

  static ComplaintCategory fromCode(Object? code) => ComplaintCategory.values
      .firstWhere((c) => c.code == code, orElse: () => ComplaintCategory.other);
}

enum ComplaintStatus {
  submitted('submitted', 'Submitted'),
  inProgress('in_progress', 'In progress'),
  resolved('resolved', 'Resolved'),
  rejected('rejected', 'Rejected'),
  closed('closed', 'Closed');

  final String code;
  final String label;
  const ComplaintStatus(this.code, this.label);

  static ComplaintStatus fromCode(Object? code) =>
      ComplaintStatus.values.firstWhere(
        (s) => s.code == code,
        orElse: () => ComplaintStatus.submitted,
      );

  bool get isOpen => this == submitted || this == inProgress;

  /// Resolving or rejecting needs a written response to the citizen.
  bool get needsResponse => this == resolved || this == rejected;
}

class Complaint {
  final String id;
  final String referenceNumber;
  final String userId;
  final String complainantName;
  final String? contactPhone;
  final String scopeId;
  final String locationText;
  final ComplaintCategory category;
  final String description;
  final ComplaintStatus status;
  final String? officialResponse;
  final DateTime? createdAt;
  final DateTime? respondedAt;

  const Complaint({
    required this.id,
    required this.referenceNumber,
    required this.userId,
    required this.complainantName,
    required this.contactPhone,
    required this.scopeId,
    required this.locationText,
    required this.category,
    required this.description,
    required this.status,
    required this.officialResponse,
    required this.createdAt,
    required this.respondedAt,
  });

  factory Complaint.fromJson(String id, Map<String, dynamic> json) {
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
    return Complaint(
      id: id,
      referenceNumber: json['referenceNumber']?.toString() ?? id,
      userId: json['userId']?.toString() ?? '',
      complainantName: json['complainantName']?.toString() ?? '',
      contactPhone: json['contactPhone']?.toString(),
      scopeId: json['scopeId']?.toString() ?? '',
      locationText: json['locationText']?.toString() ?? '',
      category: ComplaintCategory.fromCode(json['category']),
      description: json['description']?.toString() ?? '',
      status: ComplaintStatus.fromCode(json['status']),
      officialResponse: json['officialResponse']?.toString(),
      createdAt: date(json['createdAt']),
      respondedAt: date(json['respondedAt']),
    );
  }
}

class ComplaintRepository {
  final FirebaseFirestore _firestore;
  final AuditedWriteService _writer;

  ComplaintRepository({
    FirebaseFirestore? firestore,
    AuditedWriteService? writer,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _writer = writer ?? AuditedWriteService(firestore: firestore);

  CollectionReference<Map<String, dynamic>> get _complaints =>
      _firestore.collection('complaints');

  List<Complaint> _sorted(QuerySnapshot<Map<String, dynamic>> s) {
    final list = s.docs.map((d) => Complaint.fromJson(d.id, d.data())).toList();
    list.sort(
      (a, b) => (b.createdAt ?? DateTime(2100)).compareTo(
        a.createdAt ?? DateTime(2100),
      ),
    );
    return list;
  }

  /// [district] is null for the State Administrator.
  Stream<List<Complaint>> watchForOfficial(String? district) {
    final Query<Map<String, dynamic>> query = district == null
        ? _complaints
        : _complaints.where('scopeId', isEqualTo: district);
    return query.snapshots().map(_sorted);
  }

  Stream<List<Complaint>> watchMine(String uid) =>
      _complaints.where('userId', isEqualTo: uid).snapshots().map(_sorted);

  /// Reference numbers look like JSC-7K2Q9XHM.
  static String newReference([Random? random]) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = random ?? Random.secure();
    return 'JSC-${List.generate(8, (_) => alphabet[r.nextInt(alphabet.length)]).join()}';
  }

  Future<String> submit({
    required String uid,
    required String complainantName,
    required String? contactPhone,
    required String scopeId,
    required String locationText,
    required ComplaintCategory category,
    required String description,
  }) async {
    final reference = newReference();
    await _complaints.doc().set({
      'referenceNumber': reference,
      'userId': uid,
      'complainantName': complainantName,
      'contactPhone': contactPhone,
      'scopeId': scopeId,
      'locationText': locationText,
      'category': category.code,
      'description': description,
      'status': 'submitted',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return reference;
  }

  Future<void> updateStatus(
    Complaint complaint,
    ComplaintStatus status, {
    String? response,
  }) {
    final trimmed = response?.trim() ?? '';
    if (status.needsResponse && trimmed.length < 5) {
      throw ArgumentError('Write a response of at least 5 characters.');
    }
    final changes = <String, dynamic>{'status': status.code};
    if (trimmed.isNotEmpty) {
      changes['officialResponse'] = trimmed;
      changes['respondedBy'] = _writer.currentUid;
      changes['respondedAt'] = FieldValue.serverTimestamp();
    }
    return _writer.write(
      target: _complaints.doc(complaint.id),
      action: 'complaint_${status.code}',
      scopeId: complaint.scopeId,
      reason: trimmed.isEmpty ? null : trimmed,
      changes: changes,
      notify: NotificationDraft(
        recipientUid: complaint.userId,
        title: 'Complaint ${complaint.referenceNumber}: ${status.label}',
        body: trimmed.isEmpty
            ? 'Your complaint status is now ${status.label.toLowerCase()}.'
            : trimmed,
        category: 'complaint',
        refId: complaint.id,
      ),
    );
  }
}
