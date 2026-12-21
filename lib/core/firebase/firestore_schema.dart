/// Central Firestore names and shared field keys.
///
/// These constants form the client-side contract with the Firestore security
/// rules. They do not create documents or seed application data.
abstract final class FirestoreCollections {
  static const users = 'users';
  static const officialAccounts = 'official_accounts';
  static const dams = 'dams';
  static const damMeasurements = 'dam_measurements';
  static const waterSupplySchedules = 'water_supply_schedules';
  static const announcements = 'announcements';
  static const complaints = 'complaints';
  static const auditLogs = 'audit_logs';
}

abstract final class FirestoreFields {
  static const uid = 'uid';
  static const status = 'status';
  static const scopeId = 'scopeId';
  static const roles = 'roles';
  static const createdAt = 'createdAt';
  static const updatedAt = 'updatedAt';
  static const publishedAt = 'publishedAt';
  static const publicationStatus = 'publicationStatus';
  static const verificationStatus = 'verificationStatus';
  static const damId = 'damId';
  static const userId = 'userId';
}

abstract final class FirestoreValues {
  static const active = 'active';
  static const published = 'published';
  static const verified = 'verified';
}

abstract final class FirestorePaths {
  static String user(String uid) => '${FirestoreCollections.users}/$uid';

  static String officialAccount(String uid) =>
      '${FirestoreCollections.officialAccounts}/$uid';

  static String dam(String damId) => '${FirestoreCollections.dams}/$damId';

  static String damMeasurement(String measurementId) =>
      '${FirestoreCollections.damMeasurements}/$measurementId';

  static String schedule(String scheduleId) =>
      '${FirestoreCollections.waterSupplySchedules}/$scheduleId';

  static String announcement(String announcementId) =>
      '${FirestoreCollections.announcements}/$announcementId';

  static String complaint(String complaintId) =>
      '${FirestoreCollections.complaints}/$complaintId';
}
