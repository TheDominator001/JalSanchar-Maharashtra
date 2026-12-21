import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../admin/data/services/audited_write_service.dart';
import '../models/tanker_models.dart';

/// Reads and writes tanker operators, tankers and water requests.
///
/// Official changes go through [AuditedWriteService]; the Firestore rules
/// check roles, jurisdiction, operator verification and status transitions.
class TankerRepository {
  final FirebaseFirestore _firestore;
  final AuditedWriteService _writer;

  TankerRepository({FirebaseFirestore? firestore, AuditedWriteService? writer})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _writer = writer ?? AuditedWriteService(firestore: firestore);

  CollectionReference<Map<String, dynamic>> get _operators =>
      _firestore.collection('tanker_operators');
  CollectionReference<Map<String, dynamic>> get _tankers =>
      _firestore.collection('tankers');
  CollectionReference<Map<String, dynamic>> get _requests =>
      _firestore.collection('water_requests');

  /// [district] is null for the State Administrator (all districts).
  Query<Map<String, dynamic>> _scoped(
    CollectionReference<Map<String, dynamic>> collection,
    String? district,
  ) => district == null
      ? collection
      : collection.where('scopeId', isEqualTo: district);

  // ------------------------------------------------------------------
  // Operators
  // ------------------------------------------------------------------

  Stream<List<TankerOperator>> watchOperators(String? district) {
    return _scoped(_operators, district).snapshots().map(
      (s) =>
          s.docs.map((d) => TankerOperator.fromJson(d.id, d.data())).toList()
            ..sort((a, b) => a.name.compareTo(b.name)),
    );
  }

  /// Verified operators for citizens, optionally in one district.
  Stream<List<TankerOperator>> watchVerifiedOperators(String? district) {
    Query<Map<String, dynamic>> query = _operators.where(
      'verificationStatus',
      isEqualTo: 'verified',
    );
    if (district != null) {
      query = query.where('scopeId', isEqualTo: district);
    }
    return query.snapshots().map(
      (s) =>
          s.docs.map((d) => TankerOperator.fromJson(d.id, d.data())).toList()
            ..sort((a, b) => a.name.compareTo(b.name)),
    );
  }

  Future<void> addOperator({
    required String name,
    required OperatorType type,
    required String? organisation,
    required String contactPhone,
    required String scopeId,
    required List<String> serviceAreas,
  }) {
    final uid = _writer.currentUid;
    final isGovernment = type == OperatorType.government;
    final ref = _operators.doc();

    return _writer.write(
      target: ref,
      create: true,
      action: isGovernment ? 'operator_authorised' : 'operator_added',
      scopeId: scopeId,
      changes: {
        'name': name,
        'operatorType': type.code,
        'organisation': organisation,
        'contactPhone': contactPhone,
        'scopeId': scopeId,
        'serviceAreas': serviceAreas,
        'verificationStatus': isGovernment ? 'verified' : 'pending',
        'verifiedBy': isGovernment ? uid : null,
        'verifiedAt': isGovernment ? FieldValue.serverTimestamp() : null,
        'statusReason': null,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> updateOperatorDetails(
    TankerOperator operator, {
    required String name,
    required String? organisation,
    required String contactPhone,
    required List<String> serviceAreas,
  }) {
    return _writer.write(
      target: _operators.doc(operator.id),
      action: 'operator_edited',
      scopeId: operator.scopeId,
      changes: {
        'name': name,
        'organisation': organisation,
        'contactPhone': contactPhone,
        'serviceAreas': serviceAreas,
      },
    );
  }

  Future<void> setOperatorStatus(
    TankerOperator operator,
    OperatorStatus status, {
    String? reason,
  }) {
    final uid = _writer.currentUid;
    final changes = <String, dynamic>{
      'verificationStatus': status.code,
      'statusReason': reason,
    };
    if (status == OperatorStatus.verified) {
      changes['verifiedBy'] = uid;
      changes['verifiedAt'] = FieldValue.serverTimestamp();
    }

    final applicant = operator.applicantUid;
    return _writer.write(
      target: _operators.doc(operator.id),
      action: 'operator_${status.code}',
      scopeId: operator.scopeId,
      reason: reason,
      changes: changes,
      notify: applicant == null
          ? null
          : NotificationDraft(
              recipientUid: applicant,
              title: 'Operator registration ${status.label.toLowerCase()}',
              body: status == OperatorStatus.verified
                  ? '${operator.name} is now a verified tanker operator.'
                  : '${operator.name}: ${status.label}. ${reason ?? ''}'.trim(),
              category: 'tanker_operator',
              refId: operator.id,
            ),
    );
  }

  /// Verification document references (licence or permit numbers), kept
  /// private to officials and the applicant.
  Future<List<Map<String, String>>> loadDocuments(String operatorId) async {
    final snapshot = await _firestore
        .collection('operator_verifications')
        .doc(operatorId)
        .get();
    final documents = snapshot.data()?['documents'];
    if (documents is! Iterable) return [];
    return documents
        .whereType<Map>()
        .map(
          (d) => {
            'label': d['label']?.toString() ?? '',
            'reference': d['reference']?.toString() ?? '',
          },
        )
        .toList();
  }

  Future<void> saveDocuments(
    String operatorId,
    List<Map<String, String>> documents,
  ) {
    return _firestore.collection('operator_verifications').doc(operatorId).set({
      'documents': documents,
      'updatedBy': _writer.currentUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ------------------------------------------------------------------
  // Tankers
  // ------------------------------------------------------------------

  Stream<List<Tanker>> watchTankers(String? district) {
    return _scoped(_tankers, district).snapshots().map(
      (s) => s.docs.map((d) => Tanker.fromJson(d.id, d.data())).toList()
        ..sort((a, b) => a.registrationNumber.compareTo(b.registrationNumber)),
    );
  }

  Future<void> registerTanker({
    required String registrationNumber,
    required int capacityLitres,
    required TankerOperator operator,
  }) async {
    final ref = _tankers.doc(registrationNumber);
    final DocumentSnapshot<Map<String, dynamic>> existing;
    try {
      existing = await ref.get();
    } on FirebaseException {
      throw StateError(
        'Tanker $registrationNumber is already registered in another district.',
      );
    }
    if (existing.exists) {
      throw StateError('Tanker $registrationNumber is already registered.');
    }

    final uid = _writer.currentUid;
    await _writer.write(
      target: ref,
      create: true,
      action: 'tanker_registered',
      scopeId: operator.scopeId,
      changes: {
        'registrationNumber': registrationNumber,
        'capacityLitres': capacityLitres,
        'operatorId': operator.id,
        'operatorName': operator.name,
        'operatorType': operator.type.code,
        'scopeId': operator.scopeId,
        'status': 'active',
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> setTankerActive(Tanker tanker, bool active) {
    return _writer.write(
      target: _tankers.doc(tanker.registrationNumber),
      action: active ? 'tanker_activated' : 'tanker_deactivated',
      scopeId: tanker.scopeId,
      changes: {'status': active ? 'active' : 'inactive'},
    );
  }

  // ------------------------------------------------------------------
  // Water requests
  // ------------------------------------------------------------------

  Stream<List<WaterRequest>> watchRequests(String? district) {
    return _scoped(_requests, district).snapshots().map(_sortedRequests);
  }

  Stream<List<WaterRequest>> watchMyRequests(String uid) {
    return _requests
        .where('requesterUid', isEqualTo: uid)
        .snapshots()
        .map(_sortedRequests);
  }

  List<WaterRequest> _sortedRequests(QuerySnapshot<Map<String, dynamic>> s) {
    final list = s.docs
        .map((d) => WaterRequest.fromJson(d.id, d.data()))
        .toList();
    list.sort(
      (a, b) => (b.createdAt ?? DateTime(2100)).compareTo(
        a.createdAt ?? DateTime(2100),
      ),
    );
    return list;
  }

  Future<String> submitRequest({
    required String uid,
    required String requesterName,
    required String contactPhone,
    required String scopeId,
    required String areaType,
    required String locationText,
    required int quantityLitres,
    required RequestPurpose purpose,
    String? notes,
  }) async {
    final ref = _requests.doc();
    await ref.set({
      'requesterUid': uid,
      'requesterName': requesterName,
      'contactPhone': contactPhone,
      'scopeId': scopeId,
      'areaType': areaType,
      'locationText': locationText,
      'quantityLitres': quantityLitres,
      'purpose': purpose.code,
      'notes': (notes == null || notes.isEmpty) ? null : notes,
      'status': 'submitted',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> cancelRequest(String requestId, String uid) {
    return _requests.doc(requestId).update({
      'status': 'cancelled',
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> assignRequest(WaterRequest request, Tanker tanker) {
    return _writer.write(
      target: _requests.doc(request.id),
      action: 'request_assigned',
      scopeId: request.scopeId,
      changes: {
        'status': 'assigned',
        'assignedOperatorId': tanker.operatorId,
        'assignedOperatorName': tanker.operatorName,
        'assignedTankerId': tanker.registrationNumber,
        'assignedBy': _writer.currentUid,
        'assignedAt': FieldValue.serverTimestamp(),
      },
      notify: NotificationDraft(
        recipientUid: request.requesterUid,
        title: 'Tanker assigned',
        body:
            'Request ${request.reference}: tanker ${tanker.registrationNumber} '
            'from ${tanker.operatorName} has been assigned.',
        category: 'water_request',
        refId: request.id,
      ),
    );
  }

  Future<void> markInTransit(WaterRequest request) {
    return _writer.write(
      target: _requests.doc(request.id),
      action: 'request_dispatched',
      scopeId: request.scopeId,
      changes: {'status': 'in_transit'},
      notify: NotificationDraft(
        recipientUid: request.requesterUid,
        title: 'Tanker on the way',
        body: 'Request ${request.reference}: the tanker has been dispatched.',
        category: 'water_request',
        refId: request.id,
      ),
    );
  }

  Future<void> markDelivered(WaterRequest request, String? note) {
    return _writer.write(
      target: _requests.doc(request.id),
      action: 'request_delivered',
      scopeId: request.scopeId,
      reason: note,
      changes: {
        'status': 'delivered',
        'deliveredAt': FieldValue.serverTimestamp(),
        'deliveryNote': (note == null || note.isEmpty) ? null : note,
      },
      notify: NotificationDraft(
        recipientUid: request.requesterUid,
        title: 'Water delivered',
        body: 'Request ${request.reference} has been marked as delivered.',
        category: 'water_request',
        refId: request.id,
      ),
    );
  }

  Future<void> rejectRequest(WaterRequest request, String reason) {
    return _writer.write(
      target: _requests.doc(request.id),
      action: 'request_rejected',
      scopeId: request.scopeId,
      reason: reason,
      changes: {'status': 'rejected', 'statusReason': reason},
      notify: NotificationDraft(
        recipientUid: request.requesterUid,
        title: 'Request not approved',
        body: 'Request ${request.reference}: $reason',
        category: 'water_request',
        refId: request.id,
      ),
    );
  }
}
