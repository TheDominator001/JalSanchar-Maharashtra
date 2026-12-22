
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/services/maharashtra_location_service.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../../shared/services/gps_location_service.dart';

class MyAreaScreen extends StatefulWidget {
  /// Called after the area is saved.
  final VoidCallback? onSaved;

  const MyAreaScreen({super.key, this.onSaved});

  @override
  State<MyAreaScreen> createState() => _MyAreaScreenState();
}

class _MyAreaScreenState extends State<MyAreaScreen> {
  String? selectedType;

  List<MaharashtraLocation> districts = [];
  List<MaharashtraLocation> talukas = [];
  List<MaharashtraLocation> villages = [];
  List<MaharashtraLocation> gramPanchayats = [];
  List<MaharashtraLocation> urbanBodies = [];
  List<MaharashtraLocation> wards = [];
  String? selectedWardCode;
  bool loadingWards = false;

  String? selectedDistrictCode;
  String? selectedTalukaCode;
  String? selectedVillageCode;
  String? selectedGramPanchayatCode;
  String? selectedUrbanBodyCode;

  bool loadingDistricts = false;
  bool loadingTalukas = false;
  bool loadingVillages = false;
  bool loadingGramPanchayats = false;
  bool loadingUrbanBodies = false;
  bool savingArea = false;
  bool detectingCurrentLocation = false;
  Position? currentPosition;
  String? gpsError;

  String? districtError;
  String? talukaError;
  String? villageError;
  String? gramPanchayatError;
  String? urbanBodyError;

  @override
  void initState() {
    super.initState();
    _restoreSavedArea();
  }

  Future<void> _restoreSavedArea() async {
    try {
      final saved = await SelectedAreaStorage.getSavedArea();

      if (!mounted) return;

      if (saved['type'] == 'Urban') {
        await _restoreUrbanArea(saved);
        return;
      }

      if (saved['type'] != 'Rural') return;

      final districtCode = saved['districtCode'];
      final talukaCode = saved['talukaCode'];
      final villageCode = saved['villageCode'];

      if (districtCode == null ||
          talukaCode == null ||
          villageCode == null) {
        return;
      }

      setState(() {
        selectedType = 'Rural';
        loadingDistricts = true;
      });

      final districtResult =
          await MaharashtraLocationService.getDistricts();

      if (!mounted) return;

      final districtExists =
          districtResult.any((item) => item.code == districtCode);

      setState(() {
        districts = districtResult;
        loadingDistricts = false;
      });

      if (!districtExists) return;

      setState(() {
        selectedDistrictCode = districtCode;
        loadingTalukas = true;
      });

      final talukaResult =
          await MaharashtraLocationService.getTalukas(districtCode);

      if (!mounted) return;

      final talukaExists =
          talukaResult.any((item) => item.code == talukaCode);

      setState(() {
        talukas = talukaResult;
        loadingTalukas = false;
      });

      if (!talukaExists) return;

      setState(() {
        selectedTalukaCode = talukaCode;
        loadingVillages = true;
      });

      final villageResult =
          await MaharashtraLocationService.getVillages(
        districtCode: districtCode,
        talukaCode: talukaCode,
      );

      if (!mounted) return;

      final villageExists =
          villageResult.any((item) => item.code == villageCode);

      setState(() {
        villages = villageResult;
        selectedVillageCode = villageExists ? villageCode : null;
        loadingVillages = false;
      });

      if (villageExists) {
        await _loadGramPanchayat(
          villageCode,
          restoreCode: saved['gramPanchayatCode'],
        );
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadingDistricts = false;
        loadingTalukas = false;
        loadingVillages = false;
        loadingGramPanchayats = false;
        loadingUrbanBodies = false;
      });

      debugPrint('Saved area restoration error: $error');
    }
  }

  Future<void> _restoreUrbanArea(
    Map<String, String?> saved,
  ) async {
    final districtCode = saved['districtCode'];
    final urbanBodyCode = saved['urbanBodyCode'];

    if (districtCode == null || urbanBodyCode == null) return;

    setState(() {
      selectedType = 'Urban';
      loadingDistricts = true;
    });

    final districtResult =
        await MaharashtraLocationService.getDistricts();

    if (!mounted) return;

    final districtExists =
        districtResult.any((item) => item.code == districtCode);

    setState(() {
      districts = districtResult;
      loadingDistricts = false;
    });

    if (!districtExists) return;

    setState(() {
      selectedDistrictCode = districtCode;
      loadingUrbanBodies = true;
    });

    final urbanResult =
        await MaharashtraLocationService.getUrbanLocalBodies(
      districtCode: districtCode,
    );

    if (!mounted) return;

    final urbanBodyExists =
        urbanResult.any((item) => item.code == urbanBodyCode);

    setState(() {
      urbanBodies = urbanResult;
      selectedUrbanBodyCode =
          urbanBodyExists ? urbanBodyCode : null;
      loadingUrbanBodies = false;

      if (!urbanBodyExists) {
        urbanBodyError =
            'The previously saved Urban Local Body is no longer available. Please select it again.';
      }
    });

    if (urbanBodyExists) {
      await _loadWards(urbanBodyCode, keepWard: saved['wardCode']);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Area'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Select Your Area',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkBlue,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose your location to view water supply '
            'information and services.',
          ),
          const SizedBox(height: 20),
          _buildCurrentLocationSection(),
          const SizedBox(height: 24),
          const Text(
            'Select Area Type',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _AreaTypeCard(
                  title: 'Rural',
                  subtitle: 'Village / Gram Panchayat',
                  icon: Icons.agriculture_rounded,
                  selected: selectedType == 'Rural',
                  onTap: () => _selectType('Rural'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AreaTypeCard(
                  title: 'Urban',
                  subtitle: 'City / Municipal Ward',
                  icon: Icons.location_city_rounded,
                  selected: selectedType == 'Urban',
                  onTap: () => _selectType('Urban'),
                ),
              ),
            ],
          ),
          if (selectedType != null) ...[
            const SizedBox(height: 28),
            const Text(
              'Location Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            _buildDistrictDropdown(),
            const SizedBox(height: 14),

            if (selectedType == 'Rural') ...[
              _buildTalukaDropdown(),
              const SizedBox(height: 14),
              _buildVillageDropdown(),
              const SizedBox(height: 14),
              _buildGramPanchayatDropdown(),
              const SizedBox(height: 14),
              _buildPendingDropdown('Habitation'),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: selectedVillageCode != null &&
                          !savingArea
                      ? _saveSelectedArea
                      : null,
                  icon: savingArea
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    savingArea ? 'Saving Area...' : 'Save My Area',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ] else ...[
              _buildUrbanBodyDropdown(),
              const SizedBox(height: 14),
              _buildDropdown(
                label: 'Ward (optional)',
                value: selectedWardCode,
                locations: wards,
                loading: loadingWards,
                error: null,
                enabled: selectedUrbanBodyCode != null && wards.isNotEmpty,
                onChanged: (code) => setState(() => selectedWardCode = code),
              ),
              const SizedBox(height: 14),
              _buildPendingDropdown('Locality'),
              const SizedBox(height: 14),
              _buildPendingDropdown('Water Zone'),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: selectedDistrictCode != null &&
                          selectedUrbanBodyCode != null &&
                          !savingArea
                      ? _saveSelectedUrbanArea
                      : null,
                  icon: savingArea
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    savingArea ? 'Saving Area...' : 'Save My Area',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.lightBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppTheme.primaryBlue,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Location records are being connected '
                      'from verified Maharashtra sources. '
                      'Some fields will be enabled in the '
                      'next development stages.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCurrentLocationSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryBlue.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.my_location_rounded, color: AppTheme.primaryBlue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Use your current location',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Allow GPS access to detect your current coordinates. '
            'You can still select your area manually below.',
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: detectingCurrentLocation
                  ? null
                  : _detectCurrentLocation,
              icon: detectingCurrentLocation
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.gps_fixed_rounded),
              label: Text(
                detectingCurrentLocation
                    ? 'Detecting location...'
                    : 'Use My Current Location',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (currentPosition != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.lightBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GPS location detected',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Latitude: ${currentPosition!.latitude.toStringAsFixed(6)}',
                  ),
                  Text(
                    'Longitude: ${currentPosition!.longitude.toStringAsFixed(6)}',
                  ),
                  Text(
                    'Accuracy: ${currentPosition!.accuracy.toStringAsFixed(1)} metres',
                  ),
                ],
              ),
            ),
          ],
          if (gpsError != null) ...[
            const SizedBox(height: 10),
            Text(
              gpsError!,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: GpsLocationService.openAppSettings,
              icon: const Icon(Icons.settings),
              label: const Text('Open App Settings'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _detectCurrentLocation() async {
    setState(() {
      detectingCurrentLocation = true;
      gpsError = null;
    });

    try {
      final position = await GpsLocationService.getCurrentLocation();
      final address =
          await GpsLocationService.getAddressFromCoordinates(position);

      if (!mounted) return;

      setState(() {
        currentPosition = position;
      });

      if (address == null) {
        throw Exception(
          'GPS coordinates were detected, but no readable address was returned.',
        );
      }

      debugPrint('GPS ADDRESS: ${address.toString()}');

      final resultMessage = await _applyGpsAddressToArea(address);

      if (!mounted) return;

      setState(() {
        detectingCurrentLocation = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultMessage),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        detectingCurrentLocation = false;
        gpsError = error.toString().replaceFirst('Exception: ', '');
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(gpsError!),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  String _normalizeGpsPlaceName(String value) {
    return value
        .toLowerCase()
        .replaceAll(
          RegExp(
            r'municipal corporation|municipal council|nagar panchayat|cantonment board|m corp|m\. corp|corporation|council',
          ),
          '',
        )
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  Future<String> _applyGpsAddressToArea(Placemark address) async {
    // Geocoding providers commonly put the district in
    // subAdministrativeArea and the city/town in locality.
    final districtCandidates = <String>[
      address.subAdministrativeArea ?? '',
      address.locality ?? '',
    ].where((value) => value.trim().isNotEmpty).toList();

    final urbanCandidates = <String>[
      address.locality ?? '',
      address.subLocality ?? '',
      address.subAdministrativeArea ?? '',
    ].where((value) => value.trim().isNotEmpty).toList();

    final districtResult =
        await MaharashtraLocationService.getDistricts();

    MaharashtraLocation? matchedDistrict;

    for (final candidate in districtCandidates) {
      final normalizedCandidate = _normalizeGpsPlaceName(candidate);

      for (final district in districtResult) {
        final englishName =
            _normalizeGpsPlaceName(district.nameEnglish);
        final localName =
            _normalizeGpsPlaceName(district.nameLocal);

        if (normalizedCandidate.isNotEmpty &&
            (normalizedCandidate == englishName ||
                normalizedCandidate == localName)) {
          matchedDistrict = district;
          break;
        }
      }

      if (matchedDistrict != null) break;
    }

    if (matchedDistrict == null) {
      return 'GPS found ${address.locality ?? 'your location'}, but its district could not be matched. Please select your area manually.';
    }

    final urbanResult =
        await MaharashtraLocationService.getUrbanLocalBodies(
      districtCode: matchedDistrict.code,
    );

    MaharashtraLocation? matchedUrbanBody;

    for (final candidate in urbanCandidates) {
      final normalizedCandidate = _normalizeGpsPlaceName(candidate);

      for (final urbanBody in urbanResult) {
        final bodyBaseName =
            urbanBody.nameEnglish.split(' - ').first;
        final normalizedBody =
            _normalizeGpsPlaceName(bodyBaseName);
        final normalizedBodyLocal =
            _normalizeGpsPlaceName(urbanBody.nameLocal);

        if (normalizedCandidate.isNotEmpty &&
            (normalizedCandidate == normalizedBody ||
                normalizedCandidate == normalizedBodyLocal)) {
          matchedUrbanBody = urbanBody;
          break;
        }
      }

      if (matchedUrbanBody != null) break;
    }

    if (matchedUrbanBody == null) {
      return 'District ${matchedDistrict.nameEnglish} identified, but no exact matching Urban Local Body was verified. Please choose Rural or Urban manually.';
    }

    if (!mounted) {
      return 'GPS location detected.';
    }

    setState(() {
      selectedType = 'Urban';

      districts = districtResult;
      selectedDistrictCode = matchedDistrict!.code;

      talukas = [];
      villages = [];
      gramPanchayats = [];
      selectedTalukaCode = null;
      selectedVillageCode = null;
      selectedGramPanchayatCode = null;

      urbanBodies = urbanResult;
      selectedUrbanBodyCode = matchedUrbanBody!.code;

      districtError = null;
      talukaError = null;
      villageError = null;
      gramPanchayatError = null;
      urbanBodyError = null;

      loadingDistricts = false;
      loadingTalukas = false;
      loadingVillages = false;
      loadingGramPanchayats = false;
      loadingUrbanBodies = false;
    });

    return 'Location matched: ${matchedDistrict.nameEnglish} district, ${matchedUrbanBody.nameEnglish}. Urban area selected.';
  }

  Widget _buildDistrictDropdown() {
    return _buildDropdown(
      label: 'District',
      value: selectedDistrictCode,
      locations: districts,
      loading: loadingDistricts,
      error: districtError,
      enabled: true,
      onChanged: (code) {
        if (code != null) {
          _selectDistrict(code);
        }
      },
    );
  }

  Widget _buildTalukaDropdown() {
    return _buildDropdown(
      label: 'Taluka',
      value: selectedTalukaCode,
      locations: talukas,
      loading: loadingTalukas,
      error: talukaError,
      enabled: selectedDistrictCode != null,
      onChanged: (code) {
        if (code != null) {
          _selectTaluka(code);
        }
      },
    );
  }

  Widget _buildVillageDropdown() {
    return _buildDropdown(
      label: 'Village',
      value: selectedVillageCode,
      locations: villages,
      loading: loadingVillages,
      error: villageError,
      enabled: selectedTalukaCode != null,
      onChanged: (code) {
        if (code != null) {
          setState(() {
            selectedVillageCode = code;
            selectedGramPanchayatCode = null;
            gramPanchayats = [];
            gramPanchayatError = null;
          });

          _loadGramPanchayat(code);
        }
      },
    );
  }

  Widget _buildGramPanchayatDropdown() {
    return _buildDropdown(
      label: 'Gram Panchayat',
      value: selectedGramPanchayatCode,
      locations: gramPanchayats,
      loading: loadingGramPanchayats,
      error: gramPanchayatError,
      enabled: selectedVillageCode != null,
      onChanged: (code) {
        setState(() {
          selectedGramPanchayatCode = code;
        });
      },
    );
  }

  Widget _buildUrbanBodyDropdown() {
    return _buildDropdown(
      label: 'Municipal Corporation / Council / Nagar Panchayat',
      value: selectedUrbanBodyCode,
      locations: urbanBodies,
      loading: loadingUrbanBodies,
      error: urbanBodyError,
      enabled: selectedDistrictCode != null,
      onChanged: (code) {
        setState(() {
          selectedUrbanBodyCode = code;
        });
        _loadWards(code);
      },
    );
  }

  Future<void> _loadWards(String? urbanBodyCode, {String? keepWard}) async {
    setState(() {
      wards = [];
      selectedWardCode = null;
      loadingWards = urbanBodyCode != null;
    });
    if (urbanBodyCode == null) return;
    final result = await MaharashtraLocationService.getWards(urbanBodyCode);
    if (!mounted || selectedUrbanBodyCode != urbanBodyCode) return;
    setState(() {
      wards = result;
      loadingWards = false;
      if (keepWard != null && result.any((w) => w.code == keepWard)) {
        selectedWardCode = keepWard;
      }
    });
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<MaharashtraLocation> locations,
    required bool loading,
    required String? error,
    required bool enabled,
    required ValueChanged<String?> onChanged,
  }) {
    final validValue = locations.any(
      (location) => location.code == value,
    )
        ? value
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('$label-$validValue'),
          initialValue: validValue,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          hint: Text(
            loading ? 'Loading $label...' : 'Select $label',
          ),
          items: locations.map((location) {
            final displayName = location.nameLocal.isEmpty
                ? location.nameEnglish
                : '${location.nameEnglish} (${location.nameLocal})';

            return DropdownMenuItem<String>(
              value: location.code,
              child: Text(
                displayName,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: enabled && !loading && error == null
              ? onChanged
              : null,
        ),
        if (loading) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 12,
            ),
          ),
          TextButton.icon(
            onPressed: () => _retryLoading(label),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ],
    );
  }

  Widget _buildPendingDropdown(String label) {
    return DropdownButtonFormField<String>(
      key: ValueKey('pending-$label'),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      hint: const Text('Data source verification pending'),
      items: const [],
      onChanged: null,
    );
  }

  void _selectType(String type) {
    setState(() {
      selectedType = type;

      selectedDistrictCode = null;
      selectedTalukaCode = null;
      selectedVillageCode = null;
      selectedGramPanchayatCode = null;
      selectedUrbanBodyCode = null;

      districts = [];
      talukas = [];
      villages = [];
      gramPanchayats = [];
      urbanBodies = [];

      districtError = null;
      talukaError = null;
      villageError = null;
      gramPanchayatError = null;
      urbanBodyError = null;

      loadingDistricts = false;
      loadingTalukas = false;
      loadingVillages = false;
      loadingGramPanchayats = false;
      loadingUrbanBodies = false;
    });

    _loadDistricts();
  }

  Future<void> _loadDistricts() async {
    setState(() {
      loadingDistricts = true;
      districtError = null;
    });

    try {
      final result =
          await MaharashtraLocationService.getDistricts();

      if (!mounted || selectedType == null) return;

      setState(() {
        districts = result;
        loadingDistricts = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadingDistricts = false;
        districtError =
            'Could not load districts. Check internet and retry.';
      });

      debugPrint('District API error: $error');
    }
  }

  Future<void> _selectDistrict(String districtCode) async {
    final currentType = selectedType;

    setState(() {
      selectedDistrictCode = districtCode;

      selectedTalukaCode = null;
      selectedVillageCode = null;
      selectedGramPanchayatCode = null;
      selectedUrbanBodyCode = null;

      talukas = [];
      villages = [];
      gramPanchayats = [];
      urbanBodies = [];

      talukaError = null;
      villageError = null;
      gramPanchayatError = null;
      urbanBodyError = null;

      loadingTalukas = currentType == 'Rural';
      loadingVillages = false;
      loadingGramPanchayats = false;
      loadingUrbanBodies = currentType == 'Urban';
    });

    if (currentType == 'Urban') {
      await _loadUrbanBodies(districtCode);
      return;
    }

    try {
      final result =
          await MaharashtraLocationService.getTalukas(districtCode);

      if (!mounted ||
          selectedType != 'Rural' ||
          selectedDistrictCode != districtCode) {
        return;
      }

      setState(() {
        talukas = result;
        loadingTalukas = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadingTalukas = false;
        talukaError = 'Could not load talukas. Please retry.';
      });

      debugPrint('Taluka API error: $error');
    }
  }

  Future<void> _loadUrbanBodies(String districtCode) async {
    try {
      final result =
          await MaharashtraLocationService.getUrbanLocalBodies(
        districtCode: districtCode,
      );

      if (!mounted ||
          selectedType != 'Urban' ||
          selectedDistrictCode != districtCode) {
        return;
      }

      setState(() {
        urbanBodies = result;
        loadingUrbanBodies = false;

        if (result.isEmpty) {
          urbanBodyError =
              'No urban local bodies found for this district.';
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadingUrbanBodies = false;
        urbanBodyError =
            'Could not load urban local bodies. Please retry.';
      });

      debugPrint('Urban local body API error: $error');
    }
  }

  Future<void> _selectTaluka(String talukaCode) async {
    final districtCode = selectedDistrictCode;

    if (districtCode == null) return;

    setState(() {
      selectedTalukaCode = talukaCode;
      selectedVillageCode = null;
      selectedGramPanchayatCode = null;

      villages = [];
      gramPanchayats = [];

      villageError = null;
      gramPanchayatError = null;

      loadingVillages = true;
      loadingGramPanchayats = false;
    });

    try {
      final result = await MaharashtraLocationService.getVillages(
        districtCode: districtCode,
        talukaCode: talukaCode,
      );

      if (!mounted ||
          selectedDistrictCode != districtCode ||
          selectedTalukaCode != talukaCode) {
        return;
      }

      setState(() {
        villages = result;
        loadingVillages = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadingVillages = false;
        villageError = 'Could not load villages. Please retry.';
      });

      debugPrint('Village API error: $error');
    }
  }

  Future<void> _loadGramPanchayat(
    String villageCode, {
    String? restoreCode,
  }) async {
    final districtCode = selectedDistrictCode;
    final talukaCode = selectedTalukaCode;

    if (districtCode == null || talukaCode == null) return;

    setState(() {
      gramPanchayats = [];
      selectedGramPanchayatCode = null;
      loadingGramPanchayats = true;
      gramPanchayatError = null;
    });

    try {
      final result =
          await MaharashtraLocationService.getGramPanchayats(
        districtCode: districtCode,
        talukaCode: talukaCode,
        villageCode: villageCode,
      );

      if (!mounted ||
          selectedDistrictCode != districtCode ||
          selectedTalukaCode != talukaCode ||
          selectedVillageCode != villageCode) {
        return;
      }

      final savedExists = restoreCode != null &&
          result.any((item) => item.code == restoreCode);

      setState(() {
        gramPanchayats = result;
        selectedGramPanchayatCode = savedExists
            ? restoreCode
            : (result.length == 1 ? result.first.code : null);

        loadingGramPanchayats = false;

        if (result.isEmpty) {
          gramPanchayatError =
              'No matching Gram Panchayat record found.';
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loadingGramPanchayats = false;
        gramPanchayatError =
            'Could not load Gram Panchayat. Please retry.';
      });

      debugPrint('Gram Panchayat API error: $error');
    }
  }

  Future<void> _saveSelectedArea() async {
    final districtCode = selectedDistrictCode;
    final talukaCode = selectedTalukaCode;
    final villageCode = selectedVillageCode;

    if (districtCode == null ||
        talukaCode == null ||
        villageCode == null) {
      return;
    }

    final district = districts.where(
      (item) => item.code == districtCode,
    );
    final taluka = talukas.where(
      (item) => item.code == talukaCode,
    );
    final village = villages.where(
      (item) => item.code == villageCode,
    );
    final gramPanchayat = gramPanchayats.where(
      (item) => item.code == selectedGramPanchayatCode,
    );

    if (district.isEmpty || taluka.isEmpty || village.isEmpty) {
      return;
    }

    setState(() {
      savingArea = true;
    });

    try {
      await SelectedAreaStorage.saveRuralArea(
        districtCode: district.first.code,
        districtName: district.first.nameEnglish,
        talukaCode: taluka.first.code,
        talukaName: taluka.first.nameEnglish,
        villageCode: village.first.code,
        villageName: village.first.nameEnglish,
        gramPanchayatCode:
            gramPanchayat.isNotEmpty ? gramPanchayat.first.code : null,
        gramPanchayatName:
            gramPanchayat.isNotEmpty ? gramPanchayat.first.nameEnglish : null,
        gramPanchayatLocalName:
            gramPanchayat.isNotEmpty ? gramPanchayat.first.nameLocal : null,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your area has been saved successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      widget.onSaved?.call();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your area. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );

      debugPrint('Save area error: $error');
    } finally {
      if (mounted) {
        setState(() {
          savingArea = false;
        });
      }
    }
  }

  Future<void> _saveSelectedUrbanArea() async {
    final districtCode = selectedDistrictCode;
    final urbanBodyCode = selectedUrbanBodyCode;

    if (districtCode == null || urbanBodyCode == null) return;

    final district = districts.where(
      (item) => item.code == districtCode,
    );
    final urbanBody = urbanBodies.where(
      (item) => item.code == urbanBodyCode,
    );

    if (district.isEmpty || urbanBody.isEmpty) return;

    setState(() {
      savingArea = true;
    });

    try {
      await SelectedAreaStorage.saveUrbanArea(
        districtCode: district.first.code,
        districtName: district.first.nameEnglish,
        urbanBodyCode: urbanBody.first.code,
        urbanBodyName: urbanBody.first.nameEnglish,
        wardCode: selectedWardCode,
        wardName: wards
            .where((w) => w.code == selectedWardCode)
            .map((w) => w.nameEnglish)
            .firstOrNull,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your Urban area has been saved successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      widget.onSaved?.call();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your Urban area. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );

      debugPrint('Save Urban area error: $error');
    } finally {
      if (mounted) {
        setState(() {
          savingArea = false;
        });
      }
    }
  }

  void _retryLoading(String label) {
    if (label == 'District') {
      _loadDistricts();
    } else if (label == 'Taluka' &&
        selectedDistrictCode != null) {
      _selectDistrict(selectedDistrictCode!);
    } else if (label == 'Village' &&
        selectedTalukaCode != null) {
      _selectTaluka(selectedTalukaCode!);
    } else if (label == 'Gram Panchayat' &&
        selectedVillageCode != null) {
      _loadGramPanchayat(selectedVillageCode!);
    } else if (label ==
            'Municipal Corporation / Council / Nagar Panchayat' &&
        selectedDistrictCode != null) {
      _loadUrbanBodies(selectedDistrictCode!);
    }
  }
}

class _AreaTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AreaTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppTheme.lightBlue : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppTheme.primaryBlue
                : Colors.black12,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 34,
              color: AppTheme.primaryBlue,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
