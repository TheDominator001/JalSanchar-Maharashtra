import 'package:cloud_firestore/cloud_firestore.dart';

/// Whether a record is a general announcement or an important notice.
enum OfficialUpdateKind {
  announcement('announcement', 'Announcement'),
  notice('notice', 'Important notice');

  final String code;
  final String label;

  const OfficialUpdateKind(this.code, this.label);

  static OfficialUpdateKind fromCode(String? value) {
    return OfficialUpdateKind.values.firstWhere(
      (kind) => kind.code == value,
      orElse: () => OfficialUpdateKind.announcement,
    );
  }

  /// Category codes and labels offered for this kind.
  Map<String, String> get categories => switch (this) {
    OfficialUpdateKind.announcement => const {
      'supply': 'Supply',
      'interruption': 'Interruption',
      'emergency': 'Emergency',
      'general': 'General',
    },
    OfficialUpdateKind.notice => const {
      'water_supply': 'Water supply',
      'maintenance': 'Maintenance',
      'safety': 'Safety and quality',
      'public_advisory': 'Public advisory',
    },
  };
}

/// Priority of an important notice.
enum OfficialUpdatePriority {
  urgent('urgent', 'Urgent'),
  high('high', 'High'),
  normal('normal', 'Normal');

  final String code;
  final String label;

  const OfficialUpdatePriority(this.code, this.label);

  static OfficialUpdatePriority fromCode(String? value) {
    return OfficialUpdatePriority.values.firstWhere(
      (priority) => priority.code == value,
      orElse: () => OfficialUpdatePriority.normal,
    );
  }
}

/// Publication state of an announcement or notice.
enum UpdateStatus {
  draft('draft', 'Draft'),
  published('published', 'Published'),
  withdrawn('withdrawn', 'Withdrawn');

  final String code;
  final String label;

  const UpdateStatus(this.code, this.label);

  static UpdateStatus fromCode(String? value) {
    return UpdateStatus.values.firstWhere(
      (status) => status.code == value,
      orElse: () => UpdateStatus.draft,
    );
  }
}

/// An official announcement or important notice stored in `announcements`.
class OfficialUpdateModel {
  /// Scope ID for updates that apply to the whole state.
  static const String statewideScope = 'Maharashtra';

  final String id;
  final OfficialUpdateKind kind;
  final String scopeId;
  final String category;
  final OfficialUpdatePriority priority;
  final String title;
  final String message;
  final String? areaDescription;
  final DateTime? effectiveFrom;
  final DateTime? effectiveTo;
  final String dataSource;
  final UpdateStatus status;
  final DateTime? publishedAt;

  const OfficialUpdateModel({
    required this.id,
    required this.kind,
    required this.scopeId,
    required this.category,
    required this.priority,
    required this.title,
    required this.message,
    required this.dataSource,
    required this.status,
    this.areaDescription,
    this.effectiveFrom,
    this.effectiveTo,
    this.publishedAt,
  });

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  factory OfficialUpdateModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return OfficialUpdateModel(
      id: id,
      kind: OfficialUpdateKind.fromCode(data['kind']?.toString()),
      scopeId: data['scopeId']?.toString() ?? '',
      category: data['category']?.toString() ?? '',
      priority: OfficialUpdatePriority.fromCode(data['priority']?.toString()),
      title: data['title']?.toString() ?? '',
      message: data['message']?.toString() ?? '',
      areaDescription: _text(data['areaDescription']),
      effectiveFrom: _toDate(data['effectiveFrom']),
      effectiveTo: _toDate(data['effectiveTo']),
      dataSource: data['dataSource']?.toString() ?? '',
      status: UpdateStatus.fromCode(data['publicationStatus']?.toString()),
      publishedAt: _toDate(data['publishedAt']),
    );
  }

  bool get isStatewide => scopeId == statewideScope;

  String get categoryLabel => kind.categories[category] ?? 'General';

  /// Editable fields only. Workflow and audit fields are set by the
  /// repository.
  Map<String, dynamic> toEditableFields() {
    return {
      'kind': kind.code,
      'scopeId': scopeId,
      'category': category,
      'priority': priority.code,
      'title': title.trim(),
      'message': message.trim(),
      'areaDescription': areaDescription,
      'effectiveFrom': effectiveFrom == null
          ? null
          : Timestamp.fromDate(effectiveFrom!),
      'effectiveTo': effectiveTo == null
          ? null
          : Timestamp.fromDate(effectiveTo!),
      'dataSource': dataSource.trim(),
    };
  }

  /// Returns a list of problems, empty when the update can be saved.
  List<String> validate() {
    final problems = <String>[];

    if (scopeId.trim().isEmpty) {
      problems.add('Select a district or state-wide.');
    }
    if (!kind.categories.containsKey(category)) {
      problems.add('Select a category.');
    }
    if (title.trim().length < 3) {
      problems.add('Enter a title of at least 3 characters.');
    }
    if (message.trim().length < 10) {
      problems.add('Enter a message of at least 10 characters.');
    }
    if (dataSource.trim().isEmpty) {
      problems.add('Enter the issuing office or reference.');
    }
    final from = effectiveFrom;
    final to = effectiveTo;
    if (from != null && to != null && to.isBefore(from)) {
      problems.add('The end date cannot be before the start date.');
    }

    return problems;
  }
}
