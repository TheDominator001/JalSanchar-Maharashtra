import 'dart:convert';

import 'package:flutter/services.dart';

/// One district, taluka, village, Gram Panchayat, urban local body or ward.
class MaharashtraLocation {
  final String code;
  final String nameEnglish;
  final String nameLocal;

  const MaharashtraLocation({
    required this.code,
    required this.nameEnglish,
    required this.nameLocal,
  });
}

/// Maharashtra administrative areas from the official Local Government
/// Directory (LGD), bundled with the app in `assets/data/lgd`.
///
/// The files are converted from LGD's state-wise downloads (see
/// `assets/data/lgd/source.json`), so lookups need no network and no
/// insecure HTTP. Codes are LGD codes.
class MaharashtraLocationService {
  static const String _root = 'assets/data/lgd';

  /// Overridable in tests.
  static AssetBundle bundle = rootBundle;

  static final Map<String, Future<Object?>> _cache = {};

  static Future<Object?> _load(String path) {
    return _cache.putIfAbsent(path, () async {
      final text = await bundle.loadString('$_root/$path');
      return jsonDecode(text);
    });
  }

  static void clearCache() => _cache.clear();

  static MaharashtraLocation _fromRow(List<dynamic> row) => MaharashtraLocation(
    code: row[0].toString(),
    nameEnglish: row[1].toString(),
    nameLocal: row[2].toString(),
  );

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  // DISTRICTS
  static Future<List<MaharashtraLocation>> getDistricts() async {
    final data = await _load('districts.json') as List<dynamic>;
    return data.map((row) => _fromRow(row as List<dynamic>)).toList();
  }

  // TALUKAS (LGD sub-districts)
  static Future<List<MaharashtraLocation>> getTalukas(
    String districtCode,
  ) async {
    final data = await _load('subdistricts.json') as Map<String, dynamic>;
    final rows = data[districtCode] as List<dynamic>? ?? const [];
    return rows.map((row) => _fromRow(row as List<dynamic>)).toList();
  }

  static Future<Map<String, dynamic>?> _districtVillages(
    String districtCode,
  ) async {
    try {
      return await _load('villages/$districtCode.json') as Map<String, dynamic>;
    } catch (_) {
      // Fully urban districts (Mumbai City) have no villages.
      _cache.remove('villages/$districtCode.json');
      return null;
    }
  }

  // VILLAGES
  static Future<List<MaharashtraLocation>> getVillages({
    required String districtCode,
    required String talukaCode,
  }) async {
    final data = await _districtVillages(districtCode);
    final villages = data?['villages'] as Map<String, dynamic>?;
    final rows = villages?[talukaCode] as List<dynamic>? ?? const [];
    return rows.map((row) => _fromRow(row as List<dynamic>)).toList();
  }

  // GRAM PANCHAYATS: the Gram Panchayat that covers the selected village,
  // from LGD's village to Gram Panchayat mapping.
  static Future<List<MaharashtraLocation>> getGramPanchayats({
    required String districtCode,
    required String talukaCode,
    required String villageCode,
  }) async {
    final data = await _districtVillages(districtCode);
    if (data == null) return [];
    final villages = data['villages'] as Map<String, dynamic>;
    final gramPanchayats = data['gramPanchayats'] as Map<String, dynamic>;
    final rows = villages[talukaCode] as List<dynamic>? ?? const [];

    for (final row in rows) {
      final village = row as List<dynamic>;
      if (village[0].toString() != villageCode.trim()) continue;
      final gpCode = village.length > 3 ? village[3].toString() : '';
      final gp = gramPanchayats[gpCode] as List<dynamic>?;
      if (gpCode.isEmpty || gp == null) return [];
      return [
        MaharashtraLocation(
          code: gpCode,
          nameEnglish: gp[0].toString(),
          nameLocal: gp[1].toString(),
        ),
      ];
    }
    return [];
  }

  // All Gram Panchayats of a taluka, from LGD's village to Gram Panchayat
  // mapping, sorted by name.
  static Future<List<MaharashtraLocation>> getGramPanchayatsOfTaluka({
    required String districtCode,
    required String talukaCode,
  }) async {
    final data = await _districtVillages(districtCode);
    if (data == null) return [];
    final villages = data['villages'] as Map<String, dynamic>;
    final gramPanchayats = data['gramPanchayats'] as Map<String, dynamic>;
    final rows = villages[talukaCode] as List<dynamic>? ?? const [];
    final found = <String, MaharashtraLocation>{};
    for (final row in rows) {
      final village = row as List<dynamic>;
      final gpCode = village.length > 3 ? village[3].toString() : '';
      final gp = gramPanchayats[gpCode] as List<dynamic>?;
      if (gpCode.isEmpty || gp == null) continue;
      found[gpCode] ??= MaharashtraLocation(
        code: gpCode,
        nameEnglish: gp[0].toString(),
        nameLocal: gp[1].toString(),
      );
    }
    return found.values.toList()
      ..sort((a, b) => a.nameEnglish.compareTo(b.nameEnglish));
  }

  // URBAN LOCAL BODIES
  //
  // LGD's urban local body list does not name the district, so all of
  // Maharashtra's urban local bodies are offered. Those whose name matches
  // a taluka of the selected district are listed first as suggestions;
  // nothing is hidden on the basis of that guess.
  static Future<List<MaharashtraLocation>> getUrbanLocalBodies({
    required String districtCode,
  }) async {
    final data = await _load('urban_local_bodies.json') as List<dynamic>;
    final districts = await getDistricts();
    final talukas = await getTalukas(districtCode);

    final localNames = <String>{
      for (final t in talukas) _normalize(t.nameEnglish),
      for (final d in districts.where((d) => d.code == districtCode))
        _normalize(d.nameEnglish),
    };

    final all = data.map((row) {
      final r = row as List<dynamic>;
      return (
        location: MaharashtraLocation(
          code: r[0].toString(),
          nameEnglish: '${r[2]} - ${r[1]}',
          nameLocal: r[3].toString(),
        ),
        suggested: localNames.contains(_normalize(r[2].toString())),
      );
    }).toList();

    return [
      ...all.where((e) => e.suggested).map((e) => e.location),
      ...all.where((e) => !e.suggested).map((e) => e.location),
    ];
  }

  // WARDS of an urban local body.
  static Future<List<MaharashtraLocation>> getWards(
    String urbanBodyCode,
  ) async {
    final data = await _load('wards.json') as Map<String, dynamic>;
    final rows = data[urbanBodyCode] as List<dynamic>? ?? const [];
    return rows.map((row) {
      final r = row as List<dynamic>;
      final number = r[1].toString();
      final name = r[2].toString();
      return MaharashtraLocation(
        code: r[0].toString(),
        nameEnglish: name.isEmpty || name == number
            ? 'Ward $number'
            : 'Ward $number - $name',
        nameLocal: '',
      );
    }).toList()..sort(
      (a, b) => (int.tryParse(a.nameEnglish.split(' ')[1]) ?? 0).compareTo(
        int.tryParse(b.nameEnglish.split(' ')[1]) ?? 0,
      ),
    );
  }
}
