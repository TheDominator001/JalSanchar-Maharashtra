import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/firebase/firebase_service.dart';
import '../models/official_account_model.dart';

class AdminAuthService {
  const AdminAuthService();

  Stream<User?> get authStateChanges => FirebaseService.auth.authStateChanges();

  Stream<DocumentSnapshot<Map<String, dynamic>>> officialAccount(String uid) {
    return FirebaseService.officialAccounts.doc(uid).snapshots();
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await FirebaseService.auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => FirebaseService.auth.signOut();

  OfficialAccountModel accountFromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    return OfficialAccountModel.fromJson(snapshot.id, snapshot.data()!);
  }
}
