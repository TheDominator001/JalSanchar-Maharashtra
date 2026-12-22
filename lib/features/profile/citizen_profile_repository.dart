import 'package:cloud_firestore/cloud_firestore.dart';

/// Citizens are not asked for a name or other personal details: the
/// mobile number they sign in with is held by Firebase Authentication,
/// and their area is kept only on the phone. Earlier versions of the app
/// could save a profile in `users/{uid}`; this lets the citizen find and
/// delete it. The rules no longer allow writing one.
class CitizenProfileRepository {
  final FirebaseFirestore _firestore;

  CitizenProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('users').doc(uid);

  /// Whether an old saved profile exists for this citizen.
  Future<bool> hasStoredProfile(String uid) async =>
      (await _doc(uid).get()).exists;

  Future<void> delete(String uid) => _doc(uid).delete();
}
