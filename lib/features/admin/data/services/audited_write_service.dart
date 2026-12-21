import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// A notification sent to one user together with an audited change.
class NotificationDraft {
  final String recipientUid;
  final String title;
  final String body;

  /// One of: water_request, complaint, tanker_operator, video_submission,
  /// account (matches the Firestore rules).
  final String category;
  final String? refId;

  const NotificationDraft({
    required this.recipientUid,
    required this.title,
    required this.body,
    required this.category,
    this.refId,
  });
}

/// Writes an administrative change and its audit entry in one batch.
///
/// The Firestore rules refuse the change unless the audit entry named in
/// `lastAuditId` is written by the same official in the same request, so
/// every administrative action leaves a permanent record.
class AuditedWriteService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AuditedWriteService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String get currentUid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Please sign in again.');
    }
    return uid;
  }

  /// Applies [changes] to [target] (creating it when [create] is true) and
  /// writes the audit entry. The entity type is the target's collection.
  Future<void> write({
    required DocumentReference<Map<String, dynamic>> target,
    required String action,
    required Map<String, dynamic> changes,
    bool create = false,
    String? scopeId,
    String? reason,
    NotificationDraft? notify,
  }) async {
    final uid = currentUid;
    final batch = _firestore.batch();
    final auditRef = _firestore.collection('audit_logs').doc();

    final data = <String, dynamic>{
      ...changes,
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
      'lastAuditId': auditRef.id,
    };

    if (create) {
      batch.set(target, data);
    } else {
      batch.update(target, data);
    }

    batch.set(auditRef, {
      'entityType': target.parent.id,
      'entityId': target.id,
      'action': action,
      'performedBy': uid,
      'scopeId': scopeId,
      'reason': (reason == null || reason.trim().isEmpty)
          ? null
          : reason.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (notify != null && notify.recipientUid.isNotEmpty) {
      batch.set(_firestore.collection('notifications').doc(), {
        'recipientUid': notify.recipientUid,
        'title': notify.title,
        'body': notify.body,
        'category': notify.category,
        'refId': notify.refId,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw StateError(
          'You do not have permission for this action, or the record '
          'changed. Refresh and try again.',
        );
      }
      rethrow;
    }
  }
}
