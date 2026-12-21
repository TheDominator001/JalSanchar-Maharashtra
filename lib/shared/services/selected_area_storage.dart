
import 'package:shared_preferences/shared_preferences.dart';

class SelectedAreaStorage {
  static const String _typeKey = 'selected_area_type';

  static const String _districtCodeKey = 'selected_district_code';
  static const String _districtNameKey = 'selected_district_name';

  // Rural location
  static const String _talukaCodeKey = 'selected_taluka_code';
  static const String _talukaNameKey = 'selected_taluka_name';

  static const String _villageCodeKey = 'selected_village_code';
  static const String _villageNameKey = 'selected_village_name';

  static const String _gramPanchayatCodeKey =
      'selected_gram_panchayat_code';
  static const String _gramPanchayatNameKey =
      'selected_gram_panchayat_name';
  static const String _gramPanchayatLocalNameKey =
      'selected_gram_panchayat_local_name';

  // Urban location
  static const String _urbanBodyCodeKey =
      'selected_urban_body_code';
  static const String _urbanBodyNameKey =
      'selected_urban_body_name';
  static const String _wardCodeKey = 'selected_ward_code';
  static const String _wardNameKey = 'selected_ward_name';

  static Future<void> saveRuralArea({
    required String districtCode,
    required String districtName,
    required String talukaCode,
    required String talukaName,
    required String villageCode,
    required String villageName,
    String? gramPanchayatCode,
    String? gramPanchayatName,
    String? gramPanchayatLocalName,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_typeKey, 'Rural');

    await prefs.setString(_districtCodeKey, districtCode);
    await prefs.setString(_districtNameKey, districtName);

    await prefs.setString(_talukaCodeKey, talukaCode);
    await prefs.setString(_talukaNameKey, talukaName);

    await prefs.setString(_villageCodeKey, villageCode);
    await prefs.setString(_villageNameKey, villageName);

    if (gramPanchayatCode != null) {
      await prefs.setString(
        _gramPanchayatCodeKey,
        gramPanchayatCode,
      );
    } else {
      await prefs.remove(_gramPanchayatCodeKey);
    }

    if (gramPanchayatName != null) {
      await prefs.setString(
        _gramPanchayatNameKey,
        gramPanchayatName,
      );
    } else {
      await prefs.remove(_gramPanchayatNameKey);
    }

    if (gramPanchayatLocalName != null) {
      await prefs.setString(
        _gramPanchayatLocalNameKey,
        gramPanchayatLocalName,
      );
    } else {
      await prefs.remove(_gramPanchayatLocalNameKey);
    }

    // Remove old Urban selection.
    await prefs.remove(_urbanBodyCodeKey);
    await prefs.remove(_urbanBodyNameKey);
    await prefs.remove(_wardCodeKey);
    await prefs.remove(_wardNameKey);
  }

  static Future<void> saveUrbanArea({
    required String districtCode,
    required String districtName,
    required String urbanBodyCode,
    required String urbanBodyName,
    String? wardCode,
    String? wardName,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_typeKey, 'Urban');

    await prefs.setString(_districtCodeKey, districtCode);
    await prefs.setString(_districtNameKey, districtName);

    await prefs.setString(_urbanBodyCodeKey, urbanBodyCode);
    await prefs.setString(_urbanBodyNameKey, urbanBodyName);
    if (wardCode != null && wardName != null) {
      await prefs.setString(_wardCodeKey, wardCode);
      await prefs.setString(_wardNameKey, wardName);
    } else {
      await prefs.remove(_wardCodeKey);
      await prefs.remove(_wardNameKey);
    }

    // Remove old Rural selection.
    await prefs.remove(_talukaCodeKey);
    await prefs.remove(_talukaNameKey);
    await prefs.remove(_villageCodeKey);
    await prefs.remove(_villageNameKey);
    await prefs.remove(_gramPanchayatCodeKey);
    await prefs.remove(_gramPanchayatNameKey);
    await prefs.remove(_gramPanchayatLocalNameKey);
  }

  static Future<Map<String, String?>> getSavedArea() async {
    final prefs = await SharedPreferences.getInstance();

    return {
      'type': prefs.getString(_typeKey),

      'districtCode': prefs.getString(_districtCodeKey),
      'districtName': prefs.getString(_districtNameKey),

      // Rural
      'talukaCode': prefs.getString(_talukaCodeKey),
      'talukaName': prefs.getString(_talukaNameKey),

      'villageCode': prefs.getString(_villageCodeKey),
      'villageName': prefs.getString(_villageNameKey),

      'gramPanchayatCode':
          prefs.getString(_gramPanchayatCodeKey),
      'gramPanchayatName':
          prefs.getString(_gramPanchayatNameKey),
      'gramPanchayatLocalName':
          prefs.getString(_gramPanchayatLocalNameKey),

      // Urban
      'urbanBodyCode': prefs.getString(_urbanBodyCodeKey),
      'urbanBodyName': prefs.getString(_urbanBodyNameKey),
      'wardCode': prefs.getString(_wardCodeKey),
      'wardName': prefs.getString(_wardNameKey),
    };
  }

  static Future<void> clearSavedArea() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_typeKey);

    await prefs.remove(_districtCodeKey);
    await prefs.remove(_districtNameKey);

    await prefs.remove(_talukaCodeKey);
    await prefs.remove(_talukaNameKey);

    await prefs.remove(_villageCodeKey);
    await prefs.remove(_villageNameKey);

    await prefs.remove(_gramPanchayatCodeKey);
    await prefs.remove(_gramPanchayatNameKey);
    await prefs.remove(_gramPanchayatLocalNameKey);

    await prefs.remove(_urbanBodyCodeKey);
    await prefs.remove(_urbanBodyNameKey);
  }
}
