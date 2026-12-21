import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

import '../models/official_account_model.dart';

class DamImportResult {
  final int total;
  final int imported;
  final int skipped;
  final int invalid;
  final int assignedDistrict;
  final int unassignedDistrict;
  final Map<String, int> unmappedLocations;

  const DamImportResult({
    required this.total,
    required this.imported,
    required this.skipped,
    required this.invalid,
    required this.assignedDistrict,
    required this.unassignedDistrict,
    required this.unmappedLocations,
  });
}

class DamImportService {
  static const String _assetPath = 'assets/data/dams/maharashtra_dams.json';

  final FirebaseFirestore _firestore;

  DamImportService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _dams =>
      _firestore.collection('dams');

  static const Map<String, String> _districtMapping = {
    'achalpur': 'Amravati',
    'ahmadnagar': 'Ahilyanagar',
    'ahmednagar': 'Ahilyanagar',
    'ajara': 'Kolhapur',
    'akola': 'Akola',
    'amarawati': 'Amravati',
    'amravati': 'Amravati',
    'amrawati': 'Amravati',
    'aurangabad': 'Chhatrapati Sambhajinagar',
    'beed': 'Beed',
    'bid': 'Beed',
    'bhandara': 'Bhandara',
    'buldana': 'Buldhana',
    'buldhana': 'Buldhana',
    'chandgad': 'Kolhapur',
    'chandrapur': 'Chandrapur',
    'dahanu': 'Palghar',
    'deoni': 'Latur',
    'dhule': 'Dhule',
    'gadchiroli': 'Gadchiroli',
    'gadhingalaj': 'Kolhapur',
    'gondia': 'Gondia',
    'hingoli': 'Hingoli',
    'jalgaon': 'Jalgaon',
    'jalgaon jamod': 'Buldhana',
    'jalna': 'Jalna',
    'katol': 'Nagpur',
    'kolhapur': 'Kolhapur',
    'latur': 'Latur',
    'loha': 'Nanded',
    'lonavala': 'Pune',
    'mulshi': 'Pune',
    'mumbai': 'Mumbai City',
    'mumbai suburban': 'Mumbai Suburban',
    'nagpur': 'Nagpur',
    'nanded': 'Nanded',
    'nandurbar': 'Nandurbar',
    'nashik': 'Nashik',
    'nasik': 'Nashik',
    'osmanabad': 'Dharashiv',
    'palghar': 'Palghar',
    'parbhani': 'Parbhani',
    'patan': 'Satara',
    'phulambri': 'Chhatrapati Sambhajinagar',
    'pune': 'Pune',
    'radhanagari': 'Kolhapur',
    'raigad': 'Raigad',
    'ratnagiri': 'Ratnagiri',
    's solapur': 'Solapur',
    'sangli': 'Sangli',
    'satana': 'Nashik',
    'satara': 'Satara',
    'shindewahi': 'Chandrapur',
    'shindkheda': 'Dhule',
    'sindhudurg': 'Sindhudurg',
    'solapur': 'Solapur',
    'soyegaon': 'Chhatrapati Sambhajinagar',
    'tala': 'Raigad',
    'thane': 'Thane',
    'wardha': 'Wardha',
    'washim': 'Washim',
    'yavatmal': 'Yavatmal',
  };

  String _normalizeLocation(String value) {
    return value
        .toLowerCase()
        .replaceAll('.', '')
        .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Scope used for imported dams whose district could not be mapped.
  static const String unassignedScopeId = 'unassigned';

  Future<DamImportResult> importDamDatabase({
    required OfficialAccountModel account,
  }) async {
    if (!account.isActive || !account.isPersonalAdministrator) {
      throw StateError(
        'Only an active Personal Administrator can import the dam database.',
      );
    }

    final jsonString = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(jsonString);

    if (decoded is! List) {
      throw const FormatException('Dam database must contain a JSON list.');
    }

    final records = <Map<String, dynamic>>[];
    final unmapped = <String, int>{};

    var invalid = 0;
    var assignedDistrict = 0;
    var unassignedDistrict = 0;

    for (final item in decoded) {
      if (item is! Map) {
        invalid++;
        continue;
      }

      final record = Map<String, dynamic>.from(item);

      final damId = record['damId']?.toString().trim() ?? '';
      final damName = record['damName']?.toString().trim() ?? '';
      final originalLocation = record['district']?.toString().trim() ?? '';

      if (damId.isEmpty || damName.isEmpty) {
        invalid++;
        continue;
      }

      final normalizedLocation = _normalizeLocation(originalLocation);

      final district = normalizedLocation.isEmpty
          ? null
          : _districtMapping[normalizedLocation];

      if (district == null) {
        unassignedDistrict++;

        final label = originalLocation.isEmpty
            ? 'Missing district'
            : originalLocation;

        unmapped[label] = (unmapped[label] ?? 0) + 1;
      } else {
        assignedDistrict++;
      }

      final latitude = _toDouble(record['latitude']);
      final longitude = _toDouble(record['longitude']);

      if (latitude == null ||
          longitude == null ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        invalid++;
        continue;
      }

      records.add({
        'damId': damId,
        'damName': damName,

        // Null means district assignment is pending. Such dams are held in
        // the 'unassigned' scope so the Firestore rules accept them and the
        // Personal Administrator can map them to a district later.
        'district': district,
        'scopeId': district ?? unassignedScopeId,

        // Preserve the original source value.
        'sourceLocation': originalLocation,

        'taluka': record['taluka'],
        'river': record['river'],
        'latitude': latitude,
        'longitude': longitude,
        'category': record['category'],
        'dataSource': record['dataSource']?.toString() ?? 'Unknown',

        'verificationStatus': 'pending',
        'publicationStatus': 'draft',

        'createdBy': account.uid,
        'updatedBy': account.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastVerifiedAt': null,
      });
    }

    // Remove duplicate IDs from the source database.
    final seenIds = <String>{};
    final uniqueRecords = <Map<String, dynamic>>[];

    for (final record in records) {
      final id = record['damId'] as String;

      if (!seenIds.add(id)) {
        invalid++;
        continue;
      }

      uniqueRecords.add(record);
    }

    // Check which records already exist in Firestore.
    final existingIds = <String>{};

    for (var i = 0; i < uniqueRecords.length; i += 30) {
      final chunk = uniqueRecords.skip(i).take(30).toList();

      final ids = chunk.map((record) => record['damId'] as String).toList();

      final snapshot = await _dams
          .where(FieldPath.documentId, whereIn: ids)
          .get();

      existingIds.addAll(snapshot.docs.map((doc) => doc.id));
    }

    // Never overwrite existing dam records.
    final newRecords = uniqueRecords.where((record) {
      return !existingIds.contains(record['damId']);
    }).toList();

    var imported = 0;

    // Firestore allows a maximum of 500 operations per batch.
    for (var i = 0; i < newRecords.length; i += 450) {
      final chunk = newRecords.skip(i).take(450).toList();

      final batch = _firestore.batch();

      for (final record in chunk) {
        final id = record['damId'] as String;

        batch.set(_dams.doc(id), record);
      }

      await batch.commit();

      imported += chunk.length;
    }

    return DamImportResult(
      total: decoded.length,
      imported: imported,
      skipped: existingIds.length,
      invalid: invalid,
      assignedDistrict: assignedDistrict,
      unassignedDistrict: unassignedDistrict,
      unmappedLocations: unmapped,
    );
  }

  double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString());
  }
}
