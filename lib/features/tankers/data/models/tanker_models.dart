import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

List<String> _strings(Object? value) => value is Iterable
    ? value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
    : <String>[];

/// Normalises an Indian mobile number to +91XXXXXXXXXX, or returns null.
String? normaliseIndianMobile(String input) {
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  final local = digits.length == 12 && digits.startsWith('91')
      ? digits.substring(2)
      : digits.length == 11 && digits.startsWith('0')
      ? digits.substring(1)
      : digits;
  if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(local)) return null;
  return '+91$local';
}

/// Normalises a vehicle registration number such as "mh 12 ab 1234" to
/// "MH12AB1234", or returns null when it is not a valid format.
String? normaliseRegistrationNumber(String input) {
  final value = input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  return RegExp(r'^[A-Z]{2}[0-9]{2}[A-Z]{0,3}[0-9]{4}$').hasMatch(value)
      ? value
      : null;
}

enum OperatorType {
  government('government', 'Government'),
  private('private', 'Private');

  final String code;
  final String label;
  const OperatorType(this.code, this.label);

  static OperatorType fromCode(Object? code) =>
      code == 'government' ? OperatorType.government : OperatorType.private;
}

enum OperatorStatus {
  pending('pending', 'Pending verification'),
  verified('verified', 'Verified'),
  rejected('rejected', 'Rejected'),
  suspended('suspended', 'Suspended');

  final String code;
  final String label;
  const OperatorStatus(this.code, this.label);

  static OperatorStatus fromCode(Object? code) => OperatorStatus.values
      .firstWhere((s) => s.code == code, orElse: () => OperatorStatus.pending);
}

class TankerOperator {
  final String id;
  final String name;
  final OperatorType type;
  final String? organisation;
  final String contactPhone;
  final String scopeId;
  final List<String> serviceAreas;
  final OperatorStatus status;
  final String? statusReason;
  final String? applicantUid;
  final DateTime? createdAt;

  const TankerOperator({
    required this.id,
    required this.name,
    required this.type,
    required this.organisation,
    required this.contactPhone,
    required this.scopeId,
    required this.serviceAreas,
    required this.status,
    required this.statusReason,
    required this.applicantUid,
    required this.createdAt,
  });

  factory TankerOperator.fromJson(String id, Map<String, dynamic> json) {
    return TankerOperator(
      id: id,
      name: json['name']?.toString() ?? 'Unnamed operator',
      type: OperatorType.fromCode(json['operatorType']),
      organisation: json['organisation']?.toString(),
      contactPhone: json['contactPhone']?.toString() ?? '',
      scopeId: json['scopeId']?.toString() ?? '',
      serviceAreas: _strings(json['serviceAreas']),
      status: OperatorStatus.fromCode(json['verificationStatus']),
      statusReason: json['statusReason']?.toString(),
      applicantUid: json['applicantUid']?.toString(),
      createdAt: _date(json['createdAt']),
    );
  }

  bool get isVerified => status == OperatorStatus.verified;
}

class Tanker {
  final String registrationNumber;
  final int capacityLitres;
  final String operatorId;
  final String operatorName;
  final OperatorType operatorType;
  final String scopeId;
  final bool isActive;

  const Tanker({
    required this.registrationNumber,
    required this.capacityLitres,
    required this.operatorId,
    required this.operatorName,
    required this.operatorType,
    required this.scopeId,
    required this.isActive,
  });

  factory Tanker.fromJson(String id, Map<String, dynamic> json) {
    final capacity = json['capacityLitres'];
    return Tanker(
      registrationNumber: id,
      capacityLitres: capacity is num ? capacity.toInt() : 0,
      operatorId: json['operatorId']?.toString() ?? '',
      operatorName: json['operatorName']?.toString() ?? '',
      operatorType: OperatorType.fromCode(json['operatorType']),
      scopeId: json['scopeId']?.toString() ?? '',
      isActive: json['status'] == 'active',
    );
  }
}
