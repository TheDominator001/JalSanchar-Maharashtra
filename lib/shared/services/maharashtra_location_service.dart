import 'dart:convert';

import 'package:http/http.dart' as http;

class MaharashtraLocation {
  final String code;
  final String nameEnglish;
  final String nameLocal;

  const MaharashtraLocation({
    required this.code,
    required this.nameEnglish,
    required this.nameLocal,
  });

  factory MaharashtraLocation.fromJson(
    Map<String, dynamic> json, {
    required String codeKey,
    required String englishKey,
    required String localKey,
  }) {
    return MaharashtraLocation(
      code: json[codeKey]?.toString() ?? '',
      nameEnglish: json[englishKey]?.toString() ?? '',
      nameLocal: json[localKey]?.toString() ?? '',
    );
  }
}

class MaharashtraLocationService {
  static const String _baseUrl = 'http://115.124.105.220/API';

  static const Duration _timeout = Duration(seconds: 30);

  // Common API request method.
  static Future<List<dynamic>> _post(
    String endpoint, {
    Map<String, String>? queryParameters,
  }) async {
    final uri = Uri.parse('$_baseUrl/$endpoint')
        .replace(queryParameters: queryParameters);

    final response = await http.post(uri).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Location API failed: HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return decoded;
    }

    throw Exception('Unexpected location API response.');
  }

  // Normalize names for reliable comparison.
  static String _normalizeLocationName(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  // DISTRICTS.
  static Future<List<MaharashtraLocation>> getDistricts() async {
    final data = await _post('GetAllDistricts');

    return data.map((item) {
      return MaharashtraLocation.fromJson(
        Map<String, dynamic>.from(item),
        codeKey: 'districtcode',
        englishKey: 'districtnameenglish',
        localKey: 'districtlocalname',
      );
    }).toList();
  }

  // TALUKAS.
  static Future<List<MaharashtraLocation>> getTalukas(
    String districtCode,
  ) async {
    final data = await _post('GetAllTalukas');

    return data
        .where((item) => item['districtcode']?.toString() == districtCode)
        .map((item) {
          return MaharashtraLocation.fromJson(
            Map<String, dynamic>.from(item),
            codeKey: 'subdistrictcode',
            englishKey: 'subdistrictnameenglish',
            localKey: 'subdistrictlocalname',
          );
        })
        .toList();
  }

  // VILLAGES.
  static Future<List<MaharashtraLocation>> getVillages({
    required String districtCode,
    required String talukaCode,
  }) async {
    final data = await _post(
      'GetVillagesOfDistrictAndTaluka',
      queryParameters: {'distcode': districtCode, 'talukacode': talukaCode},
    );

    return data.map((item) {
      return MaharashtraLocation.fromJson(
        Map<String, dynamic>.from(item),
        codeKey: 'villagecode',
        englishKey: 'villagenameenglish',
        localKey: 'villagelocalname',
      );
    }).toList();
  }

  // RURAL: GRAM PANCHAYATS.
  // Village API and Local Bodies API use different village codes.
  // Therefore, match the selected village by its English name.
  static Future<List<MaharashtraLocation>> getGramPanchayats({
    required String districtCode,
    required String talukaCode,
    required String villageCode,
  }) async {
    // Get villages from the Village API.
    final villages = await getVillages(
      districtCode: districtCode,
      talukaCode: talukaCode,
    );

    // Identify the selected village using its Village API code.
    final selectedVillages = villages.where(
      (village) => village.code.trim() == villageCode.trim(),
    );

    if (selectedVillages.isEmpty) {
      return [];
    }

    final selectedVillageName = _normalizeLocationName(
      selectedVillages.first.nameEnglish,
    );

    // Get local bodies for the selected district.
    final data = await _post(
      'GetLocalBodiesOfDistrict',
      queryParameters: {'distcode': districtCode},
    );

    // Match district, taluka, type and village name.
    final matches = data.where((item) {
      final recordDistrict = item['districtcode']?.toString().trim() ?? '';

      final recordTaluka = item['subdistrictcode']?.toString().trim() ?? '';

      final localBodyType = item['localbodytype']?.toString().trim() ?? '';

      final localBodyName = _normalizeLocationName(
        item['localbodynameenglish']?.toString() ?? '',
      );

      return recordDistrict == districtCode.trim() &&
          recordTaluka == talukaCode.trim() &&
          localBodyType == 'G' &&
          localBodyName == selectedVillageName;
    });

    return matches.map((item) {
      return MaharashtraLocation(
        code: item['villagecode']?.toString() ?? '',
        nameEnglish: item['localbodynameenglish']?.toString() ?? '',
        nameLocal: item['localbodylocalname']?.toString() ?? '',
      );
    }).toList();
  }

  // URBAN: MUNICIPAL CORPORATIONS, MUNICIPAL COUNCILS,
  // NAGAR PANCHAYATS AND CANTONMENT BOARDS.
  static Future<List<MaharashtraLocation>> getUrbanLocalBodies({
    required String districtCode,
  }) async {
    final data = await _post(
      'GetLocalBodiesOfDistrict',
      queryParameters: {'distcode': districtCode},
    );

    final matches = data.where((item) {
      final recordDistrict = item['districtcode']?.toString().trim() ?? '';

      final type = item['localbodytype']?.toString().trim() ?? '';

      return recordDistrict == districtCode.trim() &&
          ['M', 'C', 'N', 'B'].contains(type);
    });

    return matches
        .map((item) {
          final type = item['localbodytype']?.toString().trim() ?? '';

          final category = switch (type) {
            'M' => 'Municipal Corporation',
            'C' => 'Municipal Council',
            'N' => 'Nagar Panchayat',
            'B' => 'Cantonment Board',
            _ => 'Urban Local Body',
          };

          final villageCode = item['villagecode']?.toString().trim() ?? '';

          final talukaCode = item['subdistrictcode']?.toString().trim() ?? '';

          final locationCode = villageCode.isNotEmpty
              ? villageCode
              : talukaCode;

          return MaharashtraLocation(
            code: locationCode,
            nameEnglish: '${item['localbodynameenglish'] ?? ''} - $category',
            nameLocal: item['localbodylocalname']?.toString() ?? '',
          );
        })
        .where((location) => location.code.isNotEmpty)
        .toList();
  }
}
