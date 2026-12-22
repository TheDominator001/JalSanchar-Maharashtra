import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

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
  photo('photo', 'Photo', 'image/jpeg'),
  audio('audio', 'Voice recording', 'audio/mp4');

  final String code;
  final String label;
  final String contentType;
  const MediaKind(this.code, this.label, this.contentType);

  /// Largest file accepted, matching firestore.rules. Files are kept in
  /// Firestore, which is free, so each must fit in one document.
  static const int maxBytes = 700 * 1000;

  static MediaKind fromCode(Object? code) =>
      MediaKind.values.firstWhere((k) => k.code == code, orElse: () => photo);
}

/// A photo or voice recording attached to a complaint. The file itself is
/// in `complaints/{id}/media/{mediaId}`; only the citizen who filed the
/// complaint and the officials who can see it can read it.
class ComplaintMedia {
  final MediaKind kind;
  final String mediaId;
  final int sizeBytes;

  const ComplaintMedia({
    required this.kind,
    required this.mediaId,
    required this.sizeBytes,
  });

  factory ComplaintMedia.fromJson(Map<dynamic, dynamic> json) => ComplaintMedia(
    kind: MediaKind.fromCode(json['kind']),
    mediaId: json['mediaId']?.toString() ?? '',
    sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.code,
    'mediaId': mediaId,
    'sizeBytes': sizeBytes,
  };
}

/// A file picked or recorded on the phone, not yet sent.
class PendingMedia {
  final MediaKind kind;
  final File file;
  final int sizeBytes;

  const PendingMedia(this.kind, this.file, this.sizeBytes);
}

/// The offices a complaint passes through. It starts at the lowest office
/// of its area that has an official and, while open, reaches the next
/// office up every [stepDays] days. Lower offices keep it.
class ComplaintLevels {
  static const int local = 0;
  static const int talukaOrCity = 1;
  static const int district = 2;
  static const int state = 3;

  static const int stepDays = 3;

  static String name(int level, {required bool urban}) => switch (level) {
    local => urban ? 'Ward office' : 'Gram Panchayat',
    talukaOrCity => urban ? 'City office' : 'Taluka office',
    district => 'District office',
    _ => 'State office',
  };

  /// The level an official handles complaints at, or null when they
  /// don't handle complaints. Taluka and municipal administrators without
  /// an area cover the whole district, like a district administrator.
  static int? forOfficial(OfficialAccountModel o) {
    if (!o.isActive) return null;
    if (o.isStateAdministrator) return state;
    if (o.isPersonalAdministrator) return null;
    final roles = o.roles;
    if (roles.contains(AdminRole.districtAdministrator)) return district;
    final area = o.complaintArea;
    if (roles.contains(AdminRole.talukaAdministrator) ||
        roles.contains(AdminRole.municipalAdministrator)) {
      return area == null ? district : talukaOrCity;
    }
    if (roles.contains(AdminRole.gramPanchayatOfficer) ||
        roles.contains(AdminRole.wardOfficer)) {
      return area == null ? null : local;
    }
    return null;
  }

  /// The complaint field an area official is matched on.
  static String? areaField(OfficialArea area) => switch (area.type) {
    OfficialArea.taluka => 'talukaCode',
    OfficialArea.urbanBody => 'urbanBodyCode',
    OfficialArea.gramPanchayat => 'gramPanchayatCode',
    OfficialArea.ward => 'wardCode',
    _ => null,
  };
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
  final String? gramPanchayatCode;

  /// The level the complaint started at (see [ComplaintLevels]). Null for
  /// complaints filed before levels existed.
  final int? firstLevel;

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
    this.gramPanchayatCode,
    this.firstLevel,
  });

  bool get isVoiceComplaint => submissionMode == 'recording';

  bool get isUrban => areaType == 'urban';

  /// Days a complaint may stay open at one office before it moves up.
  static const int overdueDays = ComplaintLevels.stepDays;

  /// Days a complaint may wait before someone starts work on it.
  static const int unopenedDays = 2;

  int ageInDays(DateTime now) =>
      createdAt == null ? 0 : now.difference(createdAt!).inDays;

  bool isOverdue(DateTime now) =>
      status.isOpen && ageInDays(now) >= overdueDays;

  bool isUnopened(DateTime now) =>
      status == ComplaintStatus.submitted && ageInDays(now) >= unopenedDays;

  bool needsAttention(DateTime now) => isOverdue(now) || isUnopened(now);

  /// The highest office the complaint has reached. Once it is closed it
  /// stays where it was.
  int currentLevel(DateTime now) {
    final first = firstLevel ?? ComplaintLevels.district;
    final steps = ageInDays(now) ~/ ComplaintLevels.stepDays;
    return min(ComplaintLevels.state, first + steps);
  }

  /// When the complaint reaches [level], or null if it starts there or
  /// higher.
  DateTime? reachesLevelAt(int level) {
    final first = firstLevel ?? ComplaintLevels.district;
    if (createdAt == null || level <= first) return null;
    return createdAt!.add(
      Duration(days: ComplaintLevels.stepDays * (level - first)),
    );
  }

  /// True when it came to [level] from a lower office.
  bool escalatedTo(int level) => firstLevel != null && level > firstLevel!;

  String levelName(int level) => ComplaintLevels.name(level, urban: isUrban);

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
      gramPanchayatCode: json['gramPanchayatCode']?.toString(),
      firstLevel: (json['firstLevel'] as num?)?.toInt(),
    );
  }
}

/// True when an active official below the State Administrator can see
/// this complaint now.
bool complaintHasHandler(
  Complaint complaint,
  List<OfficialAccountModel> officials, [
  DateTime? now,
]) {
  final at = now ?? DateTime.now();
  final reached = complaint.currentLevel(at);
  for (final o in officials) {
    final level = ComplaintLevels.forOfficial(o);
    if (level == null ||
        level == ComplaintLevels.state ||
        level > reached ||
        o.workingDistrict != complaint.scopeId) {
      continue;
    }
    final area = o.complaintArea;
    if (area == null) return true;
    final field = ComplaintLevels.areaField(area);
    final value = switch (field) {
      'talukaCode' => complaint.talukaCode,
      'urbanBodyCode' => complaint.urbanBodyCode,
      'gramPanchayatCode' => complaint.gramPanchayatCode,
      'wardCode' => complaint.wardCode,
      _ => null,
    };
    if (value == area.code) return true;
  }
  return false;
}

/// Combines the latest lists from several streams into one.
Stream<List<T>> _combine<T>(List<Stream<List<T>>> streams) {
  if (streams.length == 1) return streams.first;
  late StreamController<List<T>> controller;
  final latest = List<List<T>?>.filled(streams.length, null);
  final subs = <StreamSubscription<List<T>>>[];
  controller = StreamController<List<T>>(
    onListen: () {
      for (var i = 0; i < streams.length; i++) {
        subs.add(
          streams[i].listen((value) {
            latest[i] = value;
            if (latest.every((l) => l != null)) {
              controller.add([for (final l in latest) ...l!]);
            }
          }, onError: controller.addError),
        );
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}

class ComplaintRepository {
  final FirebaseFirestore _firestore;
  final AuditedWriteService _writer;

  ComplaintRepository({
    FirebaseFirestore? firestore,
    AuditedWriteService? writer,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _writer = writer ?? AuditedWriteService(firestore: firestore);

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

  /// The queries for complaints that have reached an official. Each level
  /// sees complaints that started at its level or above at once, and
  /// those from a lower office 3 days later for each step. The Firestore
  /// rules allow exactly these queries. The hour of margin covers a phone
  /// clock that runs fast.
  static List<Query<Map<String, dynamic>>> officialQueries(
    CollectionReference<Map<String, dynamic>> complaints,
    OfficialAccountModel account,
    DateTime now,
  ) {
    final level = ComplaintLevels.forOfficial(account);
    if (level == null) return const [];
    Query<Map<String, dynamic>> base = complaints;
    final district = account.workingDistrict;
    if (level < ComplaintLevels.state) {
      if (district == null) return const [];
      base = base.where('scopeId', isEqualTo: district);
      final area = account.complaintArea;
      final field = area == null ? null : ComplaintLevels.areaField(area);
      if (level < ComplaintLevels.district) {
        if (field == null) return const [];
        base = base.where(field, isEqualTo: area!.code);
      }
    }
    return [
      if (level < ComplaintLevels.state)
        base.where('firstLevel', isGreaterThanOrEqualTo: level),
      for (var first = 0; first < level; first++)
        base
            .where('firstLevel', isEqualTo: first)
            .where(
              'createdAt',
              isLessThanOrEqualTo: Timestamp.fromDate(
                now.subtract(
                  Duration(
                    days: ComplaintLevels.stepDays * (level - first),
                    hours: 1,
                  ),
                ),
              ),
            ),
    ];
  }

  /// Complaints that have reached this official, newest first. Opened
  /// again when the screen is opened, so complaints that move up while it
  /// is open appear next time.
  Stream<List<Complaint>> watchForOfficial(
    OfficialAccountModel account, {
    DateTime? now,
  }) {
    final queries = officialQueries(
      _complaints,
      account,
      now ?? DateTime.now(),
    );
    if (queries.isEmpty) return Stream.value(const []);
    return _combine([for (final q in queries) q.snapshots().map(_sorted)])
        .map((list) {
          final seen = <String>{};
          final unique = [
            for (final c in list)
              if (seen.add(c.id)) c,
          ];
          unique.sort(
            (a, b) => (b.createdAt ?? DateTime(2100)).compareTo(
              a.createdAt ?? DateTime(2100),
            ),
          );
          return unique;
        });
  }

  /// The level a new complaint starts at: the Gram Panchayat or ward if it
  /// has an official, else the taluka or city if it has one, else the
  /// district. The Firestore rules check the same thing.
  Future<int> firstLevelFor({
    required String areaType,
    String? gramPanchayatCode,
    String? talukaCode,
    String? wardCode,
    String? urbanBodyCode,
  }) async {
    final urban = areaType == 'urban';
    Future<bool> staffed(String type, String? code) async {
      if (code == null) return false;
      final doc = await _firestore
          .collection('area_officials')
          .doc('${type}_$code')
          .get();
      final uids = doc.data()?['uids'];
      return uids is List && uids.isNotEmpty;
    }

    if (await staffed(
      urban ? OfficialArea.ward : OfficialArea.gramPanchayat,
      urban ? wardCode : gramPanchayatCode,
    )) {
      return ComplaintLevels.local;
    }
    if (await staffed(
      urban ? OfficialArea.urbanBody : OfficialArea.taluka,
      urban ? urbanBodyCode : talukaCode,
    )) {
      return ComplaintLevels.talukaOrCity;
    }
    return ComplaintLevels.district;
  }

  Stream<List<Complaint>> watchMine(String uid) =>
      _complaints.where('userId', isEqualTo: uid).snapshots().map(_sorted);

  /// Reference numbers look like JSC-7K2Q9XHM.
  static String newReference([Random? random]) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = random ?? Random.secure();
    return 'JSC-${List.generate(8, (_) => alphabet[r.nextInt(alphabet.length)]).join()}';
  }

  /// Files the complaint with its photos and voice notes in one write.
  /// The citizen's name and mobile number are not stored; the sign-in
  /// identifies them.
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
    String? gramPanchayatCode,
    String? urbanBodyCode,
    String? wardCode,
    List<PendingMedia> media = const [],
  }) async {
    if (media.length > maxAttachments) {
      throw ArgumentError('Attach at most $maxAttachments files.');
    }
    final files = <List<int>>[];
    for (final m in media) {
      final bytes = await m.file.readAsBytes();
      if (bytes.length > MediaKind.maxBytes) {
        throw ArgumentError('${m.kind.label} is too large.');
      }
      files.add(bytes);
    }
    final firstLevel = await firstLevelFor(
      areaType: areaType,
      gramPanchayatCode: gramPanchayatCode,
      talukaCode: talukaCode,
      wardCode: wardCode,
      urbanBodyCode: urbanBodyCode,
    );

    final doc = _complaints.doc();
    final batch = _firestore.batch();
    for (var i = 0; i < media.length; i++) {
      batch.set(doc.collection('media').doc('$i'), {
        'kind': media[i].kind.code,
        'contentType': media[i].kind.contentType,
        'data': Blob(Uint8List.fromList(files[i])),
      });
    }
    final reference = newReference();
    batch.set(doc, {
      'referenceNumber': reference,
      'userId': uid,
      'scopeId': scopeId,
      'locationText': locationText,
      'category': category.code,
      'description': description,
      'submissionMode': submissionMode,
      'attachments': [
        for (var i = 0; i < media.length; i++)
          ComplaintMedia(
            kind: media[i].kind,
            mediaId: '$i',
            sizeBytes: files[i].length,
          ).toJson(),
      ],
      'areaType': areaType,
      'talukaCode': ?talukaCode,
      'villageCode': ?villageCode,
      'gramPanchayatCode': ?gramPanchayatCode,
      'urbanBodyCode': ?urbanBodyCode,
      'wardCode': ?wardCode,
      'firstLevel': firstLevel,
      'status': 'submitted',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return reference;
  }

  /// Saves an attachment to a file for viewing or playing.
  Future<File> downloadAttachment(
    Complaint complaint,
    ComplaintMedia media,
    Directory dir,
  ) async {
    final ext = media.kind == MediaKind.photo ? 'jpg' : 'm4a';
    final file = File('${dir.path}/${complaint.id}_${media.mediaId}.$ext');
    if (await file.exists() && await file.length() == media.sizeBytes) {
      return file;
    }
    final snap = await _complaints
        .doc(complaint.id)
        .collection('media')
        .doc(media.mediaId)
        .get();
    final data = snap.data()?['data'];
    if (data is! Blob) throw StateError('This file is no longer available.');
    await file.writeAsBytes(data.bytes, flush: true);
    return file;
  }

  /// Complaints filed before levels existed, all before this moment
  /// (matches `legacyComplaintCutoff` in firestore.rules).
  static final DateTime oldComplaintCutoff = DateTime.utc(2026, 12, 22, 13, 15);

  /// State Administrator: old complaints that have no starting level.
  Future<List<Complaint>> findOldComplaints() async {
    final snap = await _complaints
        .where('createdAt', isLessThan: Timestamp.fromDate(oldComplaintCutoff))
        .get();
    return [
      for (final d in snap.docs)
        if (!d.data().containsKey('firstLevel'))
          Complaint.fromJson(d.id, d.data()),
    ];
  }

  /// State Administrator: sends an old complaint to its district office,
  /// with an audit entry. Only the starting level changes.
  Future<void> sendOldComplaintToDistrict(Complaint complaint) {
    return _writer.write(
      target: _complaints.doc(complaint.id),
      action: 'complaint_routed',
      scopeId: complaint.scopeId,
      reason: 'Filed before complaint levels; sent to the district office.',
      changes: {'firstLevel': ComplaintLevels.district},
    );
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
