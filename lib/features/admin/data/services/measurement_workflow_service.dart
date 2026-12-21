import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Verifies, rejects and publishes dam measurements directly in Firestore.
///
/// Each action updates the measurement and writes its audit log entry in the
/// same transaction. The Firestore rules check the caller's role and
/// jurisdiction, the allowed status change, that a verifier did not record
/// the measurement, and that the matching audit entry is written. The audit
/// entry's ID is `<measurementId>_<action>`, so each action is logged once.
class MeasurementWorkflowService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  MeasurementWorkflowService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  static const actionVerified = 'measurement_verified';
  static const actionRejected = 'measurement_rejected';
  static const actionPublished = 'measurement_published';

  Future<void> verifyMeasurement(String measurementId) {
    return _transition(
      measurementId: measurementId,
      action: actionVerified,
      check: (data, uid) {
        if (data['publicationStatus'] != 'draft' ||
            data['verificationStatus'] != 'pending') {
          return 'Only pending drafts can be verified.';
        }
        if (data['recordedBy'] == uid) {
          return 'A measurement must be verified by someone other than the '
              'official who recorded it.';
        }
        return null;
      },
      changes: (uid) => {
        'verificationStatus': 'verified',
        'publicationStatus': 'pending_publication',
        'verifiedBy': uid,
        'verifiedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> rejectMeasurement({
    required String measurementId,
    required String reason,
  }) {
    final trimmed = reason.trim();

    if (trimmed.length < 5) {
      throw ArgumentError('Enter a rejection reason of at least 5 characters.');
    }

    return _transition(
      measurementId: measurementId,
      action: actionRejected,
      reason: trimmed,
      check: (data, uid) {
        if (data['publicationStatus'] != 'draft' ||
            data['verificationStatus'] != 'pending') {
          return 'Only pending drafts can be rejected.';
        }
        return null;
      },
      changes: (uid) => {
        'verificationStatus': 'rejected',
        'publicationStatus': 'rejected',
        'rejectionReason': trimmed,
        'rejectedBy': uid,
        'rejectedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> publishMeasurement(String measurementId) {
    return _transition(
      measurementId: measurementId,
      action: actionPublished,
      check: (data, uid) {
        if (data['verificationStatus'] != 'verified' ||
            data['publicationStatus'] != 'pending_publication') {
          return 'Only verified measurements awaiting publication can be '
              'published.';
        }
        return null;
      },
      changes: (uid) => {
        'publicationStatus': 'published',
        'publishedBy': uid,
        'publishedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> _transition({
    required String measurementId,
    required String action,
    required String? Function(Map<String, dynamic> data, String uid) check,
    required Map<String, dynamic> Function(String uid) changes,
    String? reason,
  }) async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Please sign in first.');
    }

    final measurementRef = _firestore
        .collection('dam_measurements')
        .doc(measurementId);
    final auditRef = _firestore
        .collection('audit_logs')
        .doc('${measurementId}_$action');

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(measurementRef);

        if (!snapshot.exists) {
          throw StateError('Measurement not found.');
        }

        final data = snapshot.data()!;
        final problem = check(data, uid);

        if (problem != null) {
          throw StateError(problem);
        }

        transaction.update(measurementRef, changes(uid));
        transaction.set(auditRef, {
          'entityType': 'dam_measurement',
          'entityId': measurementId,
          'action': action,
          'performedBy': uid,
          'scopeId': data['scopeId'],
          'reason': reason,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw StateError(
          'You are not authorized to perform this action on this '
          'measurement.',
        );
      }
      throw StateError(error.message ?? 'The operation failed.');
    }
  }
}
