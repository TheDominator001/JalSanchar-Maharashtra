import 'package:flutter/material.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../../core/services/maharashtra_location_service.dart';
import '../../data/models/official_account_model.dart';

/// What an official covers: district, and for local roles the taluka or
/// city, or the Gram Panchayat or ward with its taluka or city.
class OfficialPlace {
  final String? district;
  final OfficialArea? area;

  /// The taluka (for a Gram Panchayat) or city (for a ward) code, so the
  /// application reaches that office for approval.
  final String? parentCode;

  const OfficialPlace({this.district, this.area, this.parentCode});

  /// True when everything the role needs has been chosen.
  bool completeFor(AdminRole? role) {
    if (role == null || district == null) return false;
    final type = OfficialPlace.areaTypeFor(role);
    if (type == OfficialArea.gramPanchayat || type == OfficialArea.ward) {
      return area != null && parentCode != null;
    }
    return true;
  }

  static String? areaTypeFor(AdminRole? role) => switch (role) {
    AdminRole.talukaAdministrator => OfficialArea.taluka,
    AdminRole.municipalAdministrator => OfficialArea.urbanBody,
    AdminRole.gramPanchayatOfficer => OfficialArea.gramPanchayat,
    AdminRole.wardOfficer => OfficialArea.ward,
    _ => null,
  };
}

/// Dropdowns for the district and, depending on the role, the taluka or
/// city, Gram Panchayat or ward, from the bundled LGD lists.
class OfficialAreaPicker extends StatefulWidget {
  final AdminRole? role;
  final ValueChanged<OfficialPlace> onChanged;

  const OfficialAreaPicker({
    super.key,
    required this.role,
    required this.onChanged,
  });

  @override
  State<OfficialAreaPicker> createState() => _OfficialAreaPickerState();
}

class _OfficialAreaPickerState extends State<OfficialAreaPicker> {
  String? _district;
  String? _lgdDistrict;
  List<MaharashtraLocation> _parents = [];
  List<MaharashtraLocation> _areas = [];
  String? _parentCode;
  OfficialArea? _area;
  bool _loading = false;

  String? get _type => OfficialPlace.areaTypeFor(widget.role);

  bool get _needsParent =>
      _type == OfficialArea.gramPanchayat || _type == OfficialArea.ward;

  @override
  void didUpdateWidget(OfficialAreaPicker old) {
    super.didUpdateWidget(old);
    if (old.role != widget.role) _reload();
  }

  void _emit() => widget.onChanged(
    OfficialPlace(district: _district, area: _area, parentCode: _parentCode),
  );

  Future<void> _reload() async {
    setState(() {
      _area = null;
      _parentCode = null;
      _parents = [];
      _areas = [];
    });
    _emit();
    final type = _type;
    if (type == null || _district == null) return;
    setState(() => _loading = true);
    if (_lgdDistrict == null) {
      for (final d in await MaharashtraLocationService.getDistricts()) {
        if (DistrictScope.fromName(d.nameEnglish) == _district) {
          _lgdDistrict = d.code;
        }
      }
    }
    final code = _lgdDistrict;
    var parents = <MaharashtraLocation>[];
    var areas = <MaharashtraLocation>[];
    if (code != null) {
      switch (type) {
        case OfficialArea.taluka:
          areas = await MaharashtraLocationService.getTalukas(code);
        case OfficialArea.urbanBody:
          areas = await MaharashtraLocationService.getUrbanLocalBodies(
            districtCode: code,
          );
        case OfficialArea.gramPanchayat:
          parents = await MaharashtraLocationService.getTalukas(code);
        case OfficialArea.ward:
          parents = await MaharashtraLocationService.getUrbanLocalBodies(
            districtCode: code,
          );
      }
    }
    if (!mounted) return;
    setState(() {
      _parents = parents;
      _areas = areas;
      _loading = false;
    });
  }

  Future<void> _pickParent(String? code) async {
    setState(() {
      _parentCode = code;
      _area = null;
      _areas = [];
      _loading = code != null;
    });
    _emit();
    if (code == null) return;
    final areas = _type == OfficialArea.ward
        ? await MaharashtraLocationService.getWards(code)
        : await MaharashtraLocationService.getGramPanchayatsOfTaluka(
            districtCode: _lgdDistrict!,
            talukaCode: code,
          );
    if (!mounted) return;
    setState(() {
      _areas = areas;
      _loading = false;
    });
  }

  String _label(String type) => switch (type) {
    OfficialArea.taluka => 'Taluka',
    OfficialArea.urbanBody => 'City (urban local body)',
    OfficialArea.gramPanchayat => 'Gram Panchayat',
    _ => 'Ward',
  };

  Widget _dropdown({
    required String label,
    required String? value,
    required List<DropdownMenuItem<String?>> items,
    required ValueChanged<String?>? onChanged,
    required IconData icon,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String?>(
      key: ValueKey('$label-${items.length}-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: items,
      onChanged: onChanged,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final type = _type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _dropdown(
          label: tx('District'),
          value: _district,
          icon: Icons.map_outlined,
          items: [
            for (final d in DistrictScope.districts)
              DropdownMenuItem(value: d, child: Text(d)),
          ],
          onChanged: (v) {
            _district = v;
            _lgdDistrict = null;
            _reload();
          },
        ),
        if (type != null && _district != null) ...[
          if (_needsParent)
            _dropdown(
              label: type == OfficialArea.ward
                  ? tx('City (urban local body)')
                  : 'Taluka',
              value: _parentCode,
              icon: Icons.location_city_outlined,
              items: [
                for (final p in _parents)
                  DropdownMenuItem(
                    value: p.code,
                    child: Text(p.nameEnglish, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _loading ? null : _pickParent,
            ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: LinearProgressIndicator(),
            )
          else if (!_needsParent || _parentCode != null)
            _dropdown(
              label: _label(type),
              value: _area?.code,
              icon: Icons.place_outlined,
              items: [
                if (!_needsParent)
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(tx('Whole district')),
                  ),
                for (final a in _areas)
                  DropdownMenuItem(
                    value: a.code,
                    child: Text(a.nameEnglish, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (code) {
                final match = _areas.where((a) => a.code == code);
                setState(
                  () => _area = match.isEmpty
                      ? null
                      : OfficialArea(
                          type: type,
                          code: match.first.code,
                          name: match.first.nameEnglish,
                        ),
                );
                _emit();
              },
            ),
        ],
      ],
    );
  }
}
