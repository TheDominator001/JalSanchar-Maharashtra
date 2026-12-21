
import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/dam_measurement_model.dart';

class DamMeasurementRepository {
  static const String _assetPath =
      'assets/data/dam_measurements/maharashtra_dam_measurements.json';

  Future<List<DamMeasurementModel>> getAllMeasurements() async {
    try {
      final jsonString = await rootBundle.loadString(_assetPath);
      final decodedData = jsonDecode(jsonString);

      if (decodedData is! List) {
        throw const FormatException(
          'Dam measurements database must contain a JSON list.',
        );
      }

      final measurements = decodedData.map((item) {
        if (item is! Map) {
          throw const FormatException(
            'Invalid dam measurement record.',
          );
        }

        return DamMeasurementModel.fromJson(
          Map<String, dynamic>.from(item),
        );
      }).toList();

      final ids = <String>{};

      for (final measurement in measurements) {
        if (measurement.measurementId.trim().isEmpty ||
            measurement.damId.trim().isEmpty) {
          throw const FormatException(
            'Measurement ID and dam ID are required.',
          );
        }

        if (!ids.add(measurement.measurementId)) {
          throw FormatException(
            'Duplicate measurement ID: ${measurement.measurementId}',
          );
        }
      }

      return measurements;
    } catch (error) {
      throw Exception(
        'Unable to load dam measurements: $error',
      );
    }
  }

  Future<List<DamMeasurementModel>> getMeasurementsForDam(
    String damId,
  ) async {
    final measurements = await getAllMeasurements();

    return measurements
        .where((measurement) => measurement.damId == damId)
        .toList()
      ..sort(
        (a, b) => b.measuredAt.compareTo(a.measuredAt),
      );
  }

  Future<DamMeasurementModel?> getLatestMeasurement(
    String damId,
  ) async {
    final measurements = await getMeasurementsForDam(damId);

    if (measurements.isEmpty) return null;

    return measurements.first;
  }

  Future<List<DamMeasurementModel>> getMeasurementsForYear(
    String damId,
    int year,
  ) async {
    final measurements = await getMeasurementsForDam(damId);

    return measurements
        .where((measurement) => measurement.measuredAt.year == year)
        .toList();
  }
}
