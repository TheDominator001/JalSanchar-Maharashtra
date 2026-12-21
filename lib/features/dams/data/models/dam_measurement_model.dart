
class DamMeasurementModel {
  final String measurementId;
  final String damId;

  final DateTime measuredAt;

  final double? waterLevelMeters;
  final double? waterLevelFeet;

  final double? liveStorageMcm;
  final double? grossStorageMcm;
  final double? storagePercentage;

  final double? previousYearStorageMcm;
  final double? previousYearStoragePercentage;

  final double? dailyRainfallMm;
  final double? cumulativeRainfallMm;
  final double? evaporationMm;

  final double? inflowCusecs;
  final double? cumulativeInflowMcm;
  final double? cumulativeOutflowMcm;
  final double? rightCanalDischargeCusecs;
  final double? leftCanalDischargeCusecs;
  final double? hydropowerDischargeCusecs;
  final double? spillwayDischargeCusecs;

  final String dataSource;
  final String verificationStatus;
  final String? recordedBy;
  final DateTime? verifiedAt;

  const DamMeasurementModel({
    required this.measurementId,
    required this.damId,
    required this.measuredAt,
    this.waterLevelMeters,
    this.waterLevelFeet,
    this.liveStorageMcm,
    this.grossStorageMcm,
    this.storagePercentage,
    this.previousYearStorageMcm,
    this.previousYearStoragePercentage,
    this.dailyRainfallMm,
    this.cumulativeRainfallMm,
    this.evaporationMm,
    this.inflowCusecs,
    this.cumulativeInflowMcm,
    this.cumulativeOutflowMcm,
    this.rightCanalDischargeCusecs,
    this.leftCanalDischargeCusecs,
    this.hydropowerDischargeCusecs,
    this.spillwayDischargeCusecs,
    required this.dataSource,
    required this.verificationStatus,
    this.recordedBy,
    this.verifiedAt,
  });

  /// Only readings explicitly marked as verified may be presented as
  /// authoritative dam measurements to citizens.
  bool get isVerified =>
      verificationStatus.trim().toLowerCase() == 'verified';

  factory DamMeasurementModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return DamMeasurementModel(
      measurementId: json['measurementId']?.toString() ?? '',
      damId: json['damId']?.toString() ?? '',
      measuredAt: DateTime.parse(json['measuredAt'].toString()),
      waterLevelMeters: _toDouble(json['waterLevelMeters']),
      waterLevelFeet: _toDouble(json['waterLevelFeet']),
      liveStorageMcm: _toDouble(json['liveStorageMcm']),
      grossStorageMcm: _toDouble(json['grossStorageMcm']),
      storagePercentage: _toDouble(json['storagePercentage']),
      previousYearStorageMcm:
          _toDouble(json['previousYearStorageMcm']),
      previousYearStoragePercentage:
          _toDouble(json['previousYearStoragePercentage']),
      dailyRainfallMm: _toDouble(json['dailyRainfallMm']),
      cumulativeRainfallMm:
          _toDouble(json['cumulativeRainfallMm']),
      evaporationMm: _toDouble(json['evaporationMm']),
      inflowCusecs: _toDouble(json['inflowCusecs']),
      cumulativeInflowMcm:
          _toDouble(json['cumulativeInflowMcm']),
      cumulativeOutflowMcm:
          _toDouble(json['cumulativeOutflowMcm']),
      rightCanalDischargeCusecs:
          _toDouble(json['rightCanalDischargeCusecs']),
      leftCanalDischargeCusecs:
          _toDouble(json['leftCanalDischargeCusecs']),
      hydropowerDischargeCusecs:
          _toDouble(json['hydropowerDischargeCusecs']),
      spillwayDischargeCusecs:
          _toDouble(json['spillwayDischargeCusecs']),
      dataSource: json['dataSource']?.toString() ?? 'Unknown',
      verificationStatus:
          json['verificationStatus']?.toString() ?? 'Pending',
      recordedBy: json['recordedBy']?.toString(),
      verifiedAt: _toDateTime(json['verifiedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'measurementId': measurementId,
      'damId': damId,
      'measuredAt': measuredAt.toIso8601String(),
      'waterLevelMeters': waterLevelMeters,
      'waterLevelFeet': waterLevelFeet,
      'liveStorageMcm': liveStorageMcm,
      'grossStorageMcm': grossStorageMcm,
      'storagePercentage': storagePercentage,
      'previousYearStorageMcm': previousYearStorageMcm,
      'previousYearStoragePercentage':
          previousYearStoragePercentage,
      'dailyRainfallMm': dailyRainfallMm,
      'cumulativeRainfallMm': cumulativeRainfallMm,
      'evaporationMm': evaporationMm,
      'inflowCusecs': inflowCusecs,
      'cumulativeInflowMcm': cumulativeInflowMcm,
      'cumulativeOutflowMcm': cumulativeOutflowMcm,
      'rightCanalDischargeCusecs': rightCanalDischargeCusecs,
      'leftCanalDischargeCusecs': leftCanalDischargeCusecs,
      'hydropowerDischargeCusecs': hydropowerDischargeCusecs,
      'spillwayDischargeCusecs': spillwayDischargeCusecs,
      'dataSource': dataSource,
      'verificationStatus': verificationStatus,
      'recordedBy': recordedBy,
      'verifiedAt': verifiedAt?.toIso8601String(),
    };
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
