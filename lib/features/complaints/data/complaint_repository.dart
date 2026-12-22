import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../admin/data/models/official_account_model.dart';
import '../../admin/data/services/audited_write_service.dart';

enum ComplaintCategory {
  noSupply('no_supply', 'No water supply'),
  irregularSupply('irregular_supply', 'Irregular supply timing'),
  lowPressure('low_pressure', 'Low pressure'),
  waterQuality('water_quality', 'Water quality'),
  leakage('leakage', 'Leakage or pipe burst'),
  damagedRoad('damaged_road', 'Road dug up for pipeline'),
  tapConnection('tap_connection', 'Tap connection problem'),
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

enum MediaKind {
  photo('photo', 'Photo', 'image/jpeg', 8 * 1024 * 1024),
  video('video', 'Video', 'video/mp4', 50 * 1024 * 1024),
  audio('audio', 'Voice recording', 'audio/mp4', 10 * 1024 * 1024);

  final String code;
  final String label;
  final String contentType;

  /// Largest file accepted, matching storage.rules.
  final int maxBytes;
  const MediaKind(this.code, this.label, this.contentType, this.maxBytes);

  static MediaKind fromCode(Object? code) =>
      MediaKind.values.firstWhere((k) => k.code == code, orElse: () => photo);
}

/// A photo, video or voice recording attached to a complaint. The file is
/// in Cloud Storage under `complaint_media/{uid}/{complaintId}/` and only the
/// citizen who filed the complaint and the officials handling it can read
/// it (storage.rules).
class ComplaintMedia {
  final MediaKind kind;
  final String path;
  final int sizeBytes;

  const ComplaintMedia({
    required this.kind,
    required this.path,
    required this.sizeBytes,
  });

  factory ComplaintMedia.fromJson(Map<dynamic, dynamic> json) => ComplaintMedia(
    kind: MediaKind.fromCode(json['kind']),
    path: json['path']?.toString() ?? '',
    sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.code,
    'path': path,
    'sizeBytes': sizeBytes,
  };
}

/// A file picked or recorded on the phone, not yet uploaded.
class PendingMedia {
  final MediaKind kind;
  final File file;
  final int sizeBytes;

  const PendingMedia(this.kind, this.file, this.sizeBytes);
}

class Complaint {
  final String id;
  final String referenceNumber;
  final String userId;
  final String scopeId;
  final String locationText;
  final ComplaintCategory category;
  final String description;
  final ComplaintStatus status;
  final String? officialResponse;
  final DateTime? createdAt;
  final DateTime? respondedAt;
  final String submissionMode;
  final List<ComplaintMedia> attachments;
  final String areaType;
  final String? talukaCode;
  final String? villageCode;
  final String? urbanBodyCode;
  final String? wardCode;

  const Complaint({
    required this.id,
    required this.referenceNumber,
    required this.userId,
    required this.scopeId,
    required this.locationText,
    required this.category,
    required this.description,
    required this.status,
    required this.officialResponse,
    required this.createdAt,
    required this.respondedAt,
    this.submissionMode = 'form',
    this.attachments = const [],
    this.areaType = 'rural',
    this.talukaCode,
    this.villageCode,
    this.urbanBodyCode,
    this.wardCode,
  });

  bool get isVoiceComplaint => submissionMode == 'recording';

  /// Days a complaint may stay open before it needs attention.
  static const int overdueDays = 7;

  /// Days a complaint may wait before someone starts work on it.
  static const int unopenedDays = 2;

  int ageInDays(DateTime now) =>
      createdAt == null ? 0 : now.difference(createdAt!).inDays;

  bool isOverdue(DateTime now) =>
      status.isOpen && ageInDays(now) >= overdueDays;

  bool isUnopened(DateTime now) =>
      status == ComplaintStatus.submitted && ageInDays(now) >= unopenedDays;

  bool needsAttention(DateTime now) => isOverdue(now) || isUnopened(now);

  factory Complaint.fromJson(String id, Map<String, dynamic> json) {
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
    return Complaint(
      id: id,
      referenceNumber: json['referenceNumber']?.toString() ?? id,
      userId: json['userId']?.toString() ?? '',
      scopeId: json['scopeId']?.toString() ?? '',
      locationText: json['locationText']?.toString() ?? '',
      category: ComplaintCategory.fromCode(json['category']),
      description: json['description']?.toString() ?? '',
      status: ComplaintStatus.fromCode(json['status']),
      officialResponse: json['officialResponse']?.toString(),
      createdAt: date(json['createdAt']),
      respondedAt: date(json['respondedAt']),
      submissionMode: json['submissionMode']?.toString() ?? 'form',
      attachments: [
        for (final item in (json['attachments'] as List? ?? const []))
          if (item is Map) ComplaintMedia.fromJson(item),
      ],
      areaType: json['areaType']?.toString() ?? 'rural',
      talukaCode: json['talukaCode']?.toString(),
      villageCode: json['villageCode']?.toString(),
      urbanBodyCode: json['urbanBodyCode']?.toString(),
      wardCode: json['wardCode']?.toString(),
    );
  }
}

/// True when an active district, taluka or municipal administrator
/// would see this complaint.
bool complaintHasHandler(
  Complaint complaint,
  List<OfficialAccountModel> officials,
) {
  for (final o in officials) {
    if (!o.isActive || o.workingDistrict != complaint.scopeId) continue;
    if (o.roles.contains(AdminRole.districtAdministrator)) return true;
    final local =
        o.roles.contains(AdminRole.talukaAdministrator) ||
        o.roles.contains(AdminRole.municipalAdministrator);
    if (!local) continue;
    final area = o.complaintArea;
    if (area == null) return true;
    if (area.isTaluka && complaint.talukaCode == area.code) return true;
    if (!area.isTaluka && complaint.urbanBodyCode == area.code) return true;
  }
  return false;
}

class ComplaintRepository {
  final FirebaseFirestore _firestore;
  final AuditedWriteService _writer;
  final FirebaseStorage? _storageOverride;

  ComplaintRepository({
    FirebaseFirestore? firestore,
    AuditedWriteService? writer,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _writer = writer ?? AuditedWriteService(firestore: firestore),
       _storageOverride = storage;

  FirebaseStorage get _files => _storageOverride ?? FirebaseStorage.instance;

  static const int maxAttachments = 5;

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

  /// Complaints an official handles: everything for the State
  /// Administrator, the district for district administrators, and the
  /// assigned taluka or city for taluka and municipal administrators.
  Stream<List<Complaint>> watchForOfficial(OfficialAccountModel account) {
    final district = account.workingDistrict;
    if (district == null) return _complaints.snapshots().map(_sorted);
    var query = _complaints.where('scopeId', isEqualTo: district);
    final area = account.complaintArea;
    if (area != null) {
      query = query.where(
        area.isTaluka ? 'talukaCode' : 'urbanBodyCode',
        isEqualTo: area.code,
      );
    }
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

  /// Uploads the attachments, then files the complaint. The citizen's
  /// name and mobile number are not stored; the sign-in identifies them.
  Future<String> submit({
    required String uid,
    required String scopeId,
    required String locationText,
    required ComplaintCategory category,
    required String description,
    String submissionMode = 'form',
    String areaType = 'rural',
    String? talukaCode,
    String? villageCode,
    String? urbanBodyCode,
    String? wardCode,
    List<PendingMedia> media = const [],
    void Function(int done, int total)? onProgress,
  }) async {
    if (media.length > maxAttachments) {
      throw ArgumentError('Attach at most $maxAttachments files.');
    }
    final doc = _complaints.doc();
    final uploaded = <ComplaintMedia>[];
    try {
      for (var i = 0; i < media.length; i++) {
        onProgress?.call(i, media.length);
        uploaded.add(await _upload(uid, doc.id, i, media[i]));
      }
      onProgress?.call(media.length, media.length);

      final reference = newReference();
      await doc.set({
        'referenceNumber': reference,
        'userId': uid,
        'scopeId': scopeId,
        'locationText': locationText,
        'category': category.code,
        'description': description,
        'submissionMode': submissionMode,
        'attachments': [for (final m in uploaded) m.toJson()],
        'areaType': areaType,
        'talukaCode': ?talukaCode,
        'villageCode': ?villageCode,
        'urbanBodyCode': ?urbanBodyCode,
        'wardCode': ?wardCode,
        'status': 'submitted',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return reference;
    } catch (_) {
      // Remove files that were uploaded for a complaint that was not filed.
      for (final m in uploaded) {
        try {
          await _files.ref(m.path).delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<ComplaintMedia> _upload(
    String uid,
    String complaintId,
    int index,
    PendingMedia media,
  ) async {
    if (media.sizeBytes > media.kind.maxBytes) {
      throw ArgumentError('${media.kind.label} is too large.');
    }
    final extension = switch (media.kind) {
      MediaKind.photo => 'jpg',
      MediaKind.video => 'mp4',
      MediaKind.audio => 'm4a',
    };
    final path =
        'complaint_media/$uid/$complaintId/${index}_${media.kind.code}.$extension';
    await _files
        .ref(path)
        .putFile(
          media.file,
          SettableMetadata(contentType: media.kind.contentType),
        );
    return ComplaintMedia(
      kind: media.kind,
      path: path,
      sizeBytes: media.sizeBytes,
    );
  }

  /// Downloads an attachment for viewing. Storage rules only allow the
  /// citizen who filed the complaint and officials handling it.
  Future<File> downloadAttachment(ComplaintMedia media, Directory dir) async {
    final name = media.path.split('/').skip(2).join('_');
    final file = File('${dir.path}/$name');
    if (await file.exists() && await file.length() == media.sizeBytes) {
      return file;
    }
    await _files.ref(media.path).writeToFile(file);
    return file;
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
