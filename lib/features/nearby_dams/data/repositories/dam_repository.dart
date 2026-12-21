
import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/dam_model.dart';

class DamRepository {
  static const String _assetPath =
      'assets/data/dams/maharashtra_dams.json';

  Future<List<DamModel>> getAllDams() async {
    try {
      final jsonString = await rootBundle.loadString(_assetPath);

      final decodedData = jsonDecode(jsonString);

      if (decodedData is! List) {
        throw const FormatException(
          'Dam database must contain a JSON list.',
        );
      }

      final dams = decodedData.map((item) {
        if (item is! Map) {
          throw const FormatException(
            'Invalid dam record in database.',
          );
        }

        return DamModel.fromJson(
          Map<String, dynamic>.from(item),
        );
      }).toList();

      final ids = <String>{};

      for (final dam in dams) {
        if (dam.damId.trim().isEmpty ||
            dam.damName.trim().isEmpty) {
          throw const FormatException(
            'Dam ID and dam name are required.',
          );
        }

        if (!ids.add(dam.damId)) {
          throw FormatException(
            'Duplicate dam ID: ${dam.damId}',
          );
        }
      }

      return dams;
    } catch (error) {
      throw Exception(
        'Unable to load Maharashtra dam database: $error',
      );
    }
  }

  Future<List<DamModel>> getDamsWithCoordinates() async {
    final dams = await getAllDams();

    return dams
        .where((dam) => dam.hasCoordinates)
        .toList();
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
