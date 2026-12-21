import 'package:cloud_firestore/cloud_firestore.dart';

/// The citizen's own profile in `users/{uid}` (module 29).
class CitizenProfile {
  final String displayName;
  final String? phoneNumber;
  final String? areaType;
  final String? district;
  final String? taluka;
  final String? village;
  final String? urbanBody;
  final String? ward;
  final String? colony;

  const CitizenProfile({
    required this.displayName,
    this.phoneNumber,
    this.areaType,
    this.district,
    this.taluka,
    this.village,
    this.urbanBody,
    this.ward,
    this.colony,
  });

  factory CitizenProfile.fromJson(Map<String, dynamic> json) {
    String? text(String key) {
      final value = json[key]?.toString().trim();
      return (value == null || value.isEmpty) ? null : value;
    }

    return CitizenProfile(
      displayName: text('displayName') ?? '',
      phoneNumber: text('phoneNumber'),
      areaType: text('areaType'),
      district: text('district'),
      taluka: text('taluka'),
      village: text('village'),
      urbanBody: text('urbanBody'),
      ward: text('ward'),
      colony: text('colony'),
    );
  }

  Map<String, dynamic> toJson() => {
    'displayName': displayName,
    'phoneNumber': phoneNumber,
    'areaType': areaType,
    'district': district,
    'taluka': taluka,
    'village': village,
    'urbanBody': urbanBody,
    'ward': ward,
    'colony': colony,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  /// A one-line address for pre-filling forms.
  String get addressLine =>
      [colony, village, ward, urbanBody, taluka].whereType<String>().join(', ');
}

class CitizenProfileRepository {
  final FirebaseFirestore _firestore;

  CitizenProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<CitizenProfile?> load(String uid) async {
    try {
      final snapshot = await _doc(uid).get();
      final data = snapshot.data();
      return data == null ? null : CitizenProfile.fromJson(data);
    } on FirebaseException {
      return null;
    }
  }

  Future<void> save(String uid, CitizenProfile profile) =>
      _doc(uid).set(profile.toJson());

  Future<void> delete(String uid) => _doc(uid).delete();
}
