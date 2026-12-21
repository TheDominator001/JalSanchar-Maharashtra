import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/dam_model.dart';

/// Loads the published dam records that the Personal Administrator has
/// verified in Firestore.
typedef PublishedDamLoader = Future<List<Map<String, dynamic>>> Function();

/// Citizen-facing dam directory.
///
/// The bundled NWIC directory is the base list. Dams that the Personal
/// Administrator has verified and published in Firestore replace the bundled
/// entry with the same ID, and published dams that are only in Firestore are
/// added. Draft Firestore edits are never shown. If Firestore cannot be
/// reached, the bundled directory is used on its own.
class DamRepository {
  static const String _assetPath = 'assets/data/dams/maharashtra_dams.json';

  final PublishedDamLoader _loadPublished;

  Future<List<DamModel>>? _cache;

  DamRepository({PublishedDamLoader? publishedDamLoader})
    : _loadPublished = publishedDamLoader ?? _loadPublishedFromFirestore;

  static Future<List<Map<String, dynamic>>>
  _loadPublishedFromFirestore() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('dams')
        .where('publicationStatus', isEqualTo: 'published')
        .get();

    return snapshot.docs
        .map((doc) => {...doc.data(), 'damId': doc.id})
        .toList();
  }

  Future<List<DamModel>> getAllDams() {
    return _cache ??= _loadMerged().catchError((Object error) {
      _cache = null;
      throw error;
    });
  }

  Future<List<DamModel>> _loadMerged() async {
    final bundled = await getBundledDams();

    List<Map<String, dynamic>> published;
    try {
      published = await _loadPublished();
    } catch (error) {
      debugPrint('Published dams unavailable, using bundled list: $error');
      return bundled;
    }

    return mergePublished(bundled, published);
  }

  /// Merges published Firestore records over the bundled list.
  @visibleForTesting
  static List<DamModel> mergePublished(
    List<DamModel> bundled,
    List<Map<String, dynamic>> published,
  ) {
    final byId = <String, DamModel>{for (final dam in bundled) dam.damId: dam};

    for (final record in published) {
      final dam = DamModel.fromJson(_normalizeFirestore(record));

      if (dam.damId.trim().isEmpty || dam.damName.trim().isEmpty) continue;

      byId[dam.damId] = dam;
    }

    return byId.values.toList();
  }

  static Map<String, dynamic> _normalizeFirestore(Map<String, dynamic> data) {
    final normalized = Map<String, dynamic>.from(data);
    final verifiedAt = normalized['lastVerifiedAt'];

    if (verifiedAt is Timestamp) {
      normalized['lastVerifiedAt'] = verifiedAt.toDate().toIso8601String();
    }

    return normalized;
  }

  /// The bundled NWIC dam directory only.
  Future<List<DamModel>> getBundledDams() async {
    try {
      final jsonString = await rootBundle.loadString(_assetPath);

      final decodedData = jsonDecode(jsonString);

      if (decodedData is! List) {
        throw const FormatException('Dam database must contain a JSON list.');
      }

      final dams = decodedData.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid dam record in database.');
        }

        return DamModel.fromJson(Map<String, dynamic>.from(item));
      }).toList();

      final ids = <String>{};

      for (final dam in dams) {
        if (dam.damId.trim().isEmpty || dam.damName.trim().isEmpty) {
          throw const FormatException('Dam ID and dam name are required.');
        }

        if (!ids.add(dam.damId)) {
          throw FormatException('Duplicate dam ID: ${dam.damId}');
        }
      }

      return dams;
    } catch (error) {
      throw Exception('Unable to load Maharashtra dam database: $error');
    }
  }

  Future<List<DamModel>> getDamsWithCoordinates() async {
    final dams = await getAllDams();

    return dams.where((dam) => dam.hasCoordinates).toList();
  }

  Future<List<DamModel>> searchDams(String query) async {
    final dams = await getAllDams();

    final searchText = query.trim().toLowerCase();

    if (searchText.isEmpty) return dams;

    return dams.where((dam) {
      return dam.damName.toLowerCase().contains(searchText) ||
          (dam.district?.toLowerCase().contains(searchText) ?? false) ||
          (dam.river?.toLowerCase().contains(searchText) ?? false);
    }).toList();
  }
}
