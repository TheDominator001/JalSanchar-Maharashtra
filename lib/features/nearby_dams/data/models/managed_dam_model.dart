import 'package:cloud_firestore/cloud_firestore.dart';

class ManagedDamModel {
  final String damId;
  final String damName;

  final String? district;
  final String? taluka;
  final String? river;

  final double? latitude;
  final double? longitude;

  final String? category;

  final String dataSource;
  final String verificationStatus;
  final String publicationStatus;

  final String scopeId;

  final String createdBy;
  final String updatedBy;

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastVerifiedAt;

  const ManagedDamModel({
    required this.damId,
    required this.damName,
    this.district,
    this.taluka,
    this.river,
    this.latitude,
    this.longitude,
    this.category,
    required this.dataSource,
    required this.verificationStatus,
    required this.publicationStatus,
    required this.scopeId,
    required this.createdBy,
    required this.updatedBy,
    this.createdAt,
    this.updatedAt,
    this.lastVerifiedAt,
  });

  bool get hasCoordinates =>
      latitude != null &&
      longitude != null &&
      latitude! >= -90 &&
      latitude! <= 90 &&
      longitude! >= -180 &&
      longitude! <= 180;

  bool get isVerified => verificationStatus.toLowerCase() == 'verified';

  bool get isPublished => publicationStatus.toLowerCase() == 'published';

  factory ManagedDamModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final json = document.data() ?? {};

    return ManagedDamModel(
      damId: document.id,
      damName: json['damName']?.toString() ?? '',
      district: json['district']?.toString(),
      taluka: json['taluka']?.toString(),
      river: json['river']?.toString(),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      category: json['category']?.toString(),
      dataSource: json['dataSource']?.toString() ?? 'Unknown',
      verificationStatus: json['verificationStatus']?.toString() ?? 'pending',
      publicationStatus: json['publicationStatus']?.toString() ?? 'draft',
      scopeId: json['scopeId']?.toString() ?? '',
      createdBy: json['createdBy']?.toString() ?? '',
      updatedBy: json['updatedBy']?.toString() ?? '',
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
      lastVerifiedAt: _toDateTime(json['lastVerifiedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'damName': damName,
      'district': district,
      'taluka': taluka,
      'river': river,
      'latitude': latitude,
      'longitude': longitude,
      'category': category,
      'dataSource': dataSource,
      'verificationStatus': verificationStatus,
      'publicationStatus': publicationStatus,
      'scopeId': scopeId,
      'createdBy': createdBy,
      'updatedBy': updatedBy,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastVerifiedAt': lastVerifiedAt == null
          ? null
          : Timestamp.fromDate(lastVerifiedAt!),
    };
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
