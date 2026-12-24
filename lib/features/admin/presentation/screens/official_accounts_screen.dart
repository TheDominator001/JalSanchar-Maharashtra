import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/services/maharashtra_location_service.dart';

import '../../../../core/scope/district_scope.dart';
import '../../data/models/official_account_model.dart';
import '../../data/services/area_officials_index.dart';
import '../../data/services/audited_write_service.dart';
import '../widgets/admin_dialogs.dart';
import '../widgets/admin_feedback_state.dart';

/// State Administrator: lists approved officials and lets it suspend,
/// reactivate, or change an official's role and district. The two
/// administrator accounts are shown but can only be changed in the
/// Firebase console.
class OfficialAccountsScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const OfficialAccountsScreen({super.key, required this.account});

  @override
  State<OfficialAccountsScreen> createState() => _OfficialAccountsScreenState();
}

class _OfficialAccountsScreenState extends State<OfficialAccountsScreen> {
  final _writer = AuditedWriteService();
  final _stream = FirebaseFirestore.instance
      .collection('official_accounts')
      .snapshots();

  String _search = '';
  String? _districtFilter;
  bool _showSuspendedOnly = false;

  bool _isReserved(OfficialAccountModel account) =>
      account.roles.any(OfficialAccountModel.reservedRoles.contains);

  Future<void> _setStatus(OfficialAccountModel official, bool suspend) async {
    final reason = await AdminDialogs.askText(
      context,
      title: suspend
          ? 'Suspend ${official.displayName}?'
          : 'Reactivate account?',
      label: suspend ? tx('Reason for suspension') : tx('Note (optional)'),
      action: suspend ? tx('Suspend') : tx('Reactivate'),
      optional: !suspend,
    );
    if (reason == null || !mounted) return;

    await _run(
      () => _writer.write(
        target: FirebaseFirestore.instance
            .collection('official_accounts')
            .doc(official.uid),
        action: suspend ? 'account_suspended' : 'account_reactivated',
        changes: {
          'status': suspend ? 'suspended' : 'active',
          'statusReason': reason.isEmpty ? null : reason,
        },
        scopeId: official.scopeIds.isEmpty ? null : official.scopeIds.first,
        reason: reason,
        notify: NotificationDraft(
          recipientUid: official.uid,
          title: suspend ? 'Account suspended' : 'Account reactivated',
          body: suspend
              ? 'Your Jal Sanchar official access has been suspended. Reason: $reason'
              : 'Your Jal Sanchar official access is active again.',
          category: 'account',
        ),
      ),
      suspend ? tx('Account suspended.') : tx('Account reactivated.'),
    );
  }

  Future<void> _reassign(OfficialAccountModel official) async {
    final result = await showDialog<(AdminRole, String, OfficialArea?)>(
      context: context,
      builder: (_) => _ReassignDialog(official: official),
    );
    if (result == null || !mounted) return;

    final (role, district, area) = result;
    final where = area == null
        ? '$district district'
        : '${area.name}, $district';
    await _run(
      () => _writer.write(
        target: FirebaseFirestore.instance
            .collection('official_accounts')
            .doc(official.uid),
        action: 'account_reassigned',
        changes: {
          'roles': [role.code],
          'scopeIds': [district],
          'area': area?.toJson(),
        },
        scopeId: district,
        reason: 'Role ${role.label}, $where',
        notify: NotificationDraft(
          recipientUid: official.uid,
          title: 'Access updated',
          body: 'Your role is now ${role.label} for $where.',
          category: 'account',
        ),
      ),
      'Role and area updated.',
    );
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      // New complaints start at the lowest office with an official, so the
      // list of staffed areas must follow every change.
      await AreaOfficialsIndex().rebuild(_writer.currentUid);
      if (mounted) AdminDialogs.showMessage(context, success, success: true);
    } catch (error) {
      if (mounted) {
        AdminDialogs.showMessage(context, AdminDialogs.describe(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tx('Official Accounts')),
        actions: [
          IconButton(
            tooltip: tx('Refresh which areas have an official'),
            icon: const Icon(Icons.sync),
            onPressed: () =>
                _run(() async {}, 'Complaint routing updated for all areas.'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: tx('Search by name'),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _districtFilter,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tx('District'),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(tx('All districts')),
                      ),
                      ...DistrictScope.districts.map(
                        (d) =>
                            DropdownMenuItem<String?>(value: d, child: Text(d)),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _districtFilter = value),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(tx('Suspended')),
                  selected: _showSuspendedOnly,
                  onSelected: (value) =>
                      setState(() => _showSuspendedOnly = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AdminFeedbackState(
                    icon: Icons.lock_outline,
                    title: tx('Unable to load accounts'),
                    message: tx('Check your connection and permissions.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final accounts =
                    snapshot.data!.docs
                        .map(
                          (d) => OfficialAccountModel.fromJson(d.id, d.data()),
                        )
                        .where((a) => a.uid != widget.account.uid)
                        .where(
                          (a) =>
                              _search.isEmpty ||
                              a.displayName.toLowerCase().contains(_search),
                        )
                        .where(
                          (a) =>
                              _districtFilter == null ||
                              a.scopeIds.contains(_districtFilter),
                        )
                        .where((a) => !_showSuspendedOnly || !a.isActive)
                        .toList()
                      ..sort((a, b) => a.displayName.compareTo(b.displayName));

                if (accounts.isEmpty) {
                  return AdminFeedbackState(
                    icon: Icons.people_outline,
                    title: tx('No officials found'),
                    message: tx('Approved officials will appear here.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: accounts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _buildTile(accounts[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(OfficialAccountModel official) {
    final reserved = _isReserved(official);
    final area = official.complaintArea;
    final scope = [
      ?area?.name,
      official.scopeIds.join(', '),
    ].where((p) => p.isNotEmpty).join(', ');

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.fill(
            official.isActive ? Colors.green.shade100 : Colors.red.shade100,
          ),
          child: Icon(
            official.isActive ? Icons.verified_user : Icons.block,
            color: AppTheme.ink(official.isActive ? Colors.green : Colors.red),
          ),
        ),
        title: Text(official.displayName),
        subtitle: Text(
          '${official.primaryRoleLabel}'
          '${scope.isEmpty ? '' : ' · $scope'}'
          '${official.isActive ? '' : ' · Suspended'}'
          '${reserved ? tx('\nManaged in the Firebase console') : ''}',
        ),
        isThreeLine: reserved,
        trailing: reserved
            ? null
            : PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'suspend':
                      _setStatus(official, true);
                    case 'reactivate':
                      _setStatus(official, false);
                    case 'reassign':
                      _reassign(official);
                  }
                },
                itemBuilder: (_) => [
                  if (official.isActive)
                    PopupMenuItem(
                      value: 'suspend',
                      child: Text(tx('Suspend access')),
                    )
                  else
                    PopupMenuItem(
                      value: 'reactivate',
                      child: Text(tx('Reactivate access')),
                    ),
                  PopupMenuItem(
                    value: 'reassign',
                    child: Text(tx('Change role, district or area')),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ReassignDialog extends StatefulWidget {
  final OfficialAccountModel official;

  const _ReassignDialog({required this.official});

  @override
  State<_ReassignDialog> createState() => _ReassignDialogState();
}

class _ReassignDialogState extends State<_ReassignDialog> {
  late AdminRole? _role = widget.official.roles.isEmpty
      ? null
      : widget.official.roles.first;
  late String? _district = DistrictScope.fromName(
    widget.official.scopeIds.isEmpty ? '' : widget.official.scopeIds.first,
  );
  late OfficialArea? _area = widget.official.area;
  List<MaharashtraLocation> _areaOptions = [];
  bool _loadingAreas = false;

  /// For Gram Panchayat and ward officers: the taluka or city whose
  /// Gram Panchayats or wards are listed.
  List<MaharashtraLocation> _parentOptions = [];
  String? _parentCode;
  String? _lgdDistrictCode;

  final _roles = AdminRole.values
      .where((r) => !OfficialAccountModel.reservedRoles.contains(r))
      .toList();

  String? get _areaType => switch (_role) {
    AdminRole.talukaAdministrator => OfficialArea.taluka,
    AdminRole.municipalAdministrator => OfficialArea.urbanBody,
    AdminRole.gramPanchayatOfficer => OfficialArea.gramPanchayat,
    AdminRole.wardOfficer => OfficialArea.ward,
    _ => null,
  };

  bool get _needsParent =>
      _areaType == OfficialArea.gramPanchayat || _areaType == OfficialArea.ward;

  /// Gram Panchayat and ward officers must have their area.
  bool get _areaRequired => _needsParent;

  @override
  void initState() {
    super.initState();
    _loadAreas(keepSelection: true);
  }

  /// Talukas, cities, Gram Panchayats or wards of the chosen district,
  /// from the bundled LGD data.
  Future<void> _loadAreas({bool keepSelection = false}) async {
    final type = _areaType;
    final district = _district;
    if (!keepSelection || _area?.type != type) _area = null;
    if (!keepSelection) _parentCode = null;
    if (type == null || district == null) {
      setState(() {
        _areaOptions = [];
        _parentOptions = [];
      });
      return;
    }
    setState(() => _loadingAreas = true);
    final districts = await MaharashtraLocationService.getDistricts();
    MaharashtraLocation? lgd;
    for (final d in districts) {
      if (DistrictScope.fromName(d.nameEnglish) == district) lgd = d;
    }
    _lgdDistrictCode = lgd?.code;
    var options = <MaharashtraLocation>[];
    var parents = <MaharashtraLocation>[];
    if (lgd != null) {
      switch (type) {
        case OfficialArea.taluka:
          options = await MaharashtraLocationService.getTalukas(lgd.code);
        case OfficialArea.urbanBody:
          options = await MaharashtraLocationService.getUrbanLocalBodies(
            districtCode: lgd.code,
          );
        case OfficialArea.gramPanchayat:
          parents = await MaharashtraLocationService.getTalukas(lgd.code);
        case OfficialArea.ward:
          parents = await MaharashtraLocationService.getUrbanLocalBodies(
            districtCode: lgd.code,
          );
      }
    }
    if (_needsParent && _parentCode == null && _area != null) {
      _parentCode = await _findParent(type, parents);
    }
    if (_needsParent && _parentCode != null) {
      options = await _childrenOf(type, _parentCode!);
    }
    if (!mounted) return;
    setState(() {
      _parentOptions = parents;
      _areaOptions = options;
      _loadingAreas = false;
      if (_area != null && !options.any((o) => o.code == _area!.code)) {
        _area = null;
      }
    });
  }

  Future<List<MaharashtraLocation>> _childrenOf(
    String type,
    String parentCode,
  ) async {
    if (type == OfficialArea.ward) {
      return MaharashtraLocationService.getWards(parentCode);
    }
    final district = _lgdDistrictCode;
    if (district == null) return [];
    return MaharashtraLocationService.getGramPanchayatsOfTaluka(
      districtCode: district,
      talukaCode: parentCode,
    );
  }

  /// The taluka or city of the official's current Gram Panchayat or ward.
  Future<String?> _findParent(
    String type,
    List<MaharashtraLocation> parents,
  ) async {
    for (final p in parents) {
      final children = await _childrenOf(type, p.code);
      if (children.any((c) => c.code == _area!.code)) return p.code;
    }
    return null;
  }

  Future<void> _pickParent(String? code) async {
    setState(() {
      _parentCode = code;
      _area = null;
      _loadingAreas = true;
    });
    final type = _areaType;
    final options = code == null || type == null
        ? <MaharashtraLocation>[]
        : await _childrenOf(type, code);
    if (!mounted) return;
    setState(() {
      _areaOptions = options;
      _loadingAreas = false;
    });
  }

  String _areaLabel(String type) => switch (type) {
    OfficialArea.taluka => 'Taluka',
    OfficialArea.urbanBody => 'City (urban local body)',
    OfficialArea.gramPanchayat => 'Gram Panchayat',
    _ => 'Ward',
  };

  @override
  Widget build(BuildContext context) {
    final type = _areaType;
    return AlertDialog(
      title: Text('Change access for ${widget.official.displayName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<AdminRole>(
              initialValue: _roles.contains(_role) ? _role : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: tx('Role')),
              items: _roles
                  .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                  .toList(),
              onChanged: (value) {
                setState(() => _role = value);
                _loadAreas();
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _district,
              isExpanded: true,
              decoration: InputDecoration(labelText: tx('District')),
              items: DistrictScope.districts
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (value) {
                setState(() => _district = value);
                _loadAreas();
              },
            ),
            if (type != null) ...[
              const SizedBox(height: 12),
              if (_needsParent) ...[
                DropdownButtonFormField<String?>(
                  key: ValueKey('parent-$type-$_district-$_parentCode'),
                  initialValue: _parentCode,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: type == OfficialArea.ward
                        ? tx('City (urban local body)')
                        : 'Taluka',
                  ),
                  items: [
                    for (final p in _parentOptions)
                      DropdownMenuItem<String?>(
                        value: p.code,
                        child: Text(
                          p.nameEnglish,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _loadingAreas ? null : _pickParent,
                ),
                const SizedBox(height: 12),
              ],
              if (_loadingAreas)
                const LinearProgressIndicator()
              else
                DropdownButtonFormField<String?>(
                  key: ValueKey('$type-$_district-${_areaOptions.length}'),
                  initialValue: _area?.code,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _areaLabel(type),
                    helperText: _needsParent
                        ? tx(
                            'Complaints from here come to this official first.',
                          )
                        : 'Complaints from this area go to this official.',
                  ),
                  items: [
                    if (!_areaRequired)
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(tx('Whole district')),
                      ),
                    for (final o in _areaOptions)
                      DropdownMenuItem<String?>(
                        value: o.code,
                        child: Text(
                          o.nameEnglish,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (code) => setState(() {
                    final match = _areaOptions.where((o) => o.code == code);
                    _area = match.isEmpty
                        ? null
                        : OfficialArea(
                            type: type,
                            code: match.first.code,
                            name: match.first.nameEnglish,
                          );
                  }),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tx('Cancel')),
        ),
        FilledButton(
          onPressed:
              _role == null ||
                  _district == null ||
                  _loadingAreas ||
                  (_areaRequired && _area == null)
              ? null
              : () =>
                    Navigator.of(context)
                        .pop((_role!, _district!, type == null ? null : _area)),
          child: Text(tx('Save')),
        ),
      ],
    );
  }
}
