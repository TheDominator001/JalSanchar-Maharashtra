import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firestore_schema.dart';

/// Single access point for Firebase SDK instances and Firestore collections.
///
/// Application bootstrap must call [initialize] after FlutterFire generates
/// platform options for the existing `jalsanchar` project.
class FirebaseService {
  FirebaseService._();

  static Future<FirebaseApp> initialize({FirebaseOptions? options}) {
    if (Firebase.apps.isNotEmpty) {
      return Future.value(Firebase.app());
    }

    if (kIsWeb && options == null) {
      throw StateError(
        'FirebaseOptions are required for web. Run FlutterFire configuration '
        'for the existing jalsanchar project before enabling Firebase.',
      );
    }

    return Firebase.initializeApp(options: options);
  }

  static FirebaseAuth get auth => FirebaseAuth.instance;

  static FirebaseFirestore get firestore => FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get users =>
      firestore.collection(FirestoreCollections.users);

  static CollectionReference<Map<String, dynamic>> get officialAccounts =>
      firestore.collection(FirestoreCollections.officialAccounts);

  static CollectionReference<Map<String, dynamic>> get dams =>
      firestore.collection(FirestoreCollections.dams);

  static CollectionReference<Map<String, dynamic>> get damMeasurements =>
      firestore.collection(FirestoreCollections.damMeasurements);

  static CollectionReference<Map<String, dynamic>> get waterSupplySchedules =>
      firestore.collection(FirestoreCollections.waterSupplySchedules);

  static CollectionReference<Map<String, dynamic>> get announcements =>
      firestore.collection(FirestoreCollections.announcements);

  static CollectionReference<Map<String, dynamic>> get complaints =>
      firestore.collection(FirestoreCollections.complaints);

  static CollectionReference<Map<String, dynamic>> get auditLogs =>
      firestore.collection(FirestoreCollections.auditLogs);

  static CollectionReference<Map<String, dynamic>> collection(
    String collectionName,
  ) {
    return firestore.collection(collectionName);
  }
}
