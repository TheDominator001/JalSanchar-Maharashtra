
class DamModel {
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

  final DateTime? lastVerifiedAt;

  const DamModel({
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
    this.lastVerifiedAt,
  });

  bool get hasCoordinates =>
      latitude != null &&
      longitude != null &&
      latitude! >= -90 &&
      latitude! <= 90 &&
      longitude! >= -180 &&
      longitude! <= 180;

  factory DamModel.fromJson(Map<String, dynamic> json) {
    return DamModel(
      damId: json['damId']?.toString() ?? '',
      damName: json['damName']?.toString() ?? '',
      district: json['district']?.toString(),
      taluka: json['taluka']?.toString(),
      river: json['river']?.toString(),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      category: json['category']?.toString(),
      dataSource: json['dataSource']?.toString() ?? 'Unknown',
      verificationStatus:
          json['verificationStatus']?.toString() ?? 'Pending',
      lastVerifiedAt: DateTime.tryParse(
        json['lastVerifiedAt']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'damId': damId,
      'damName': damName,
      'district': district,
      'taluka': taluka,
      'river': river,
      'latitude': latitude,
      'longitude': longitude,
      'category': category,
      'dataSource': dataSource,
      'verificationStatus': verificationStatus,
      'lastVerifiedAt': lastVerifiedAt?.toIso8601String(),
    };
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
