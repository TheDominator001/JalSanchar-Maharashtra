import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../core/scope/district_scope.dart';
import '../../data/models/official_account_model.dart';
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
      label: suspend ? 'Reason for suspension' : 'Note (optional)',
      action: suspend ? 'Suspend' : 'Reactivate',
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
      suspend ? 'Account suspended.' : 'Account reactivated.',
    );
  }

  Future<void> _reassign(OfficialAccountModel official) async {
    final result = await showDialog<(AdminRole, String)>(
      context: context,
      builder: (_) => _ReassignDialog(official: official),
    );
    if (result == null || !mounted) return;

    final (role, district) = result;
    await _run(
      () => _writer.write(
        target: FirebaseFirestore.instance
            .collection('official_accounts')
            .doc(official.uid),
        action: 'account_reassigned',
        changes: {
          'roles': [role.code],
          'scopeIds': [district],
        },
        scopeId: district,
        reason: 'Role ${role.label}, district $district',
        notify: NotificationDraft(
          recipientUid: official.uid,
          title: 'Access updated',
          body: 'Your role is now ${role.label} for $district district.',
          category: 'account',
        ),
      ),
      'Role and district updated.',
    );
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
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
      appBar: AppBar(title: const Text('Official Accounts')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search by name',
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
                    decoration: const InputDecoration(
                      labelText: 'District',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All districts'),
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
                  label: const Text('Suspended'),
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
                  return const AdminFeedbackState(
                    icon: Icons.lock_outline,
                    title: 'Unable to load accounts',
                    message: 'Check your connection and permissions.',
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
                  return const AdminFeedbackState(
                    icon: Icons.people_outline,
                    title: 'No officials found',
                    message: 'Approved officials will appear here.',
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
    final scope = official.scopeIds.join(', ');

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: official.isActive
              ? Colors.green.shade100
              : Colors.red.shade100,
          child: Icon(
            official.isActive ? Icons.verified_user : Icons.block,
            color: official.isActive ? Colors.green : Colors.red,
          ),
        ),
        title: Text(official.displayName),
        subtitle: Text(
          '${official.primaryRoleLabel}'
          '${scope.isEmpty ? '' : ' · $scope'}'
          '${official.isActive ? '' : ' · Suspended'}'
          '${reserved ? '\nManaged in the Firebase console' : ''}',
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
                    const PopupMenuItem(
                      value: 'suspend',
                      child: Text('Suspend access'),
                    )
                  else
                    const PopupMenuItem(
                      value: 'reactivate',
                      child: Text('Reactivate access'),
                    ),
                  const PopupMenuItem(
                    value: 'reassign',
                    child: Text('Change role or district'),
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

  final _roles = AdminRole.values
      .where((r) => !OfficialAccountModel.reservedRoles.contains(r))
      .toList();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Change access for ${widget.official.displayName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<AdminRole>(
            initialValue: _roles.contains(_role) ? _role : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Role'),
            items: _roles
                .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                .toList(),
            onChanged: (value) => setState(() => _role = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _district,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'District'),
            items: DistrictScope.districts
                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                .toList(),
            onChanged: (value) => setState(() => _district = value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _role == null || _district == null
              ? null
              : () => Navigator.of(context).pop((_role!, _district!)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
