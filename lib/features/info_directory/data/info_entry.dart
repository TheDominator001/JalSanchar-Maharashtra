import 'package:cloud_firestore/cloud_firestore.dart';

import '../../admin/data/services/audited_write_service.dart';

/// State-wide entries use this scope.
const String statewideScope = 'Maharashtra';

enum InfoKind {
  scheme('scheme', 'Government scheme'),
  contact('contact', 'Help contact');

  final String code;
  final String label;
  const InfoKind(this.code, this.label);

  static InfoKind fromCode(Object? code) =>
      code == 'contact' ? InfoKind.contact : InfoKind.scheme;
}

/// A government scheme (module 35) or help contact (module 36), entered by
/// officials from an official source.
class InfoEntry {
  final String id;
  final InfoKind kind;
  final String scopeId;
  final String title;
  final String description;
  final String? eligibility;
  final String? phone;
  final String? email;
  final String? website;
  final String officialSource;
  final String publicationStatus;
  final DateTime? updatedAt;

  const InfoEntry({
    required this.id,
    required this.kind,
    required this.scopeId,
    required this.title,
    required this.description,
    this.eligibility,
    this.phone,
    this.email,
    this.website,
    required this.officialSource,
    required this.publicationStatus,
    this.updatedAt,
  });

  factory InfoEntry.fromJson(String id, Map<String, dynamic> json) {
    String? text(String key) {
      final v = json[key]?.toString().trim();
      return (v == null || v.isEmpty) ? null : v;
    }

    final updated = json['updatedAt'];
    return InfoEntry(
      id: id,
      kind: InfoKind.fromCode(json['kind']),
      scopeId: text('scopeId') ?? statewideScope,
      title: text('title') ?? '',
      description: text('description') ?? '',
      eligibility: text('eligibility'),
      phone: text('phone'),
      email: text('email'),
      website: text('website'),
      officialSource: text('officialSource') ?? '',
      publicationStatus: text('publicationStatus') ?? 'draft',
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }

  bool get isPublished => publicationStatus == 'published';
}

class InfoDirectoryRepository {
  final FirebaseFirestore _firestore;
  final AuditedWriteService _writer;

  InfoDirectoryRepository({
    FirebaseFirestore? firestore,
    AuditedWriteService? writer,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _writer = writer ?? AuditedWriteService(firestore: firestore);

  CollectionReference<Map<String, dynamic>> get _entries =>
      _firestore.collection('info_directory');

  List<InfoEntry> _map(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => InfoEntry.fromJson(d.id, d.data())).toList()..sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );

  /// Published entries of [kind] for the state and the citizen's district.
  Stream<List<InfoEntry>> watchPublished(InfoKind kind, String? district) {
    return _entries
        .where('publicationStatus', isEqualTo: 'published')
        .where('kind', isEqualTo: kind.code)
        .snapshots()
        .map(
          (s) => _map(s)
              .where(
                (e) =>
                    e.scopeId == statewideScope ||
                    district == null ||
                    e.scopeId == district,
              )
              .toList(),
        );
  }

  /// Entries an official manages: all for the State Administrator,
  /// otherwise the official's district.
  Stream<List<InfoEntry>> watchForOfficial(String? district) {
    final query = district == null
        ? _entries
        : _entries.where('scopeId', isEqualTo: district);
    return query.snapshots().map(_map);
  }

  Future<void> save({
    InfoEntry? existing,
    required InfoKind kind,
    required String scopeId,
    required String title,
    required String description,
    String? eligibility,
    String? phone,
    String? email,
    String? website,
    required String officialSource,
    required bool publish,
  }) {
    String? clean(String? v) =>
        (v == null || v.trim().isEmpty) ? null : v.trim();
    final changes = <String, dynamic>{
      'kind': kind.code,
      'scopeId': scopeId,
      'title': title.trim(),
      'description': description.trim(),
      'eligibility': clean(eligibility),
      'phone': clean(phone),
      'email': clean(email),
      'website': clean(website),
      'officialSource': officialSource.trim(),
      'publicationStatus': publish ? 'published' : 'draft',
    };
    if (existing == null) {
      changes['createdBy'] = _writer.currentUid;
      changes['createdAt'] = FieldValue.serverTimestamp();
    }
    return _writer.write(
      target: existing == null ? _entries.doc() : _entries.doc(existing.id),
      create: existing == null,
      action: publish ? 'info_published' : 'info_saved_draft',
      scopeId: scopeId,
      changes: changes,
    );
  }

  Future<void> withdraw(InfoEntry entry) => _writer.write(
    target: _entries.doc(entry.id),
    action: 'info_withdrawn',
    scopeId: entry.scopeId,
    changes: {'publicationStatus': 'withdrawn'},
  );
}
