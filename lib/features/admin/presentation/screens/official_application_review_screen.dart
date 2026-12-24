import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../data/models/official_account_model.dart';
import '../../data/services/application_approvals.dart';

class OfficialApplicationReviewScreen extends StatelessWidget {
  final OfficialAccountModel account;

  const OfficialApplicationReviewScreen({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    final applications =
        ApplicationApprovals.pending(account)?.snapshots() ??
        const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();

    return Scaffold(
      appBar: AppBar(title: Text(tx('Official Applications'))),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: applications,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load applications.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 70,
                    color: AppTheme.ink(Colors.grey),
                  ),
                  SizedBox(height: 16),
                  Text(
                    tx('No Pending Applications'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    tx('New official applications will appear here.'),
                    style: TextStyle(color: AppTheme.ink(AppTheme.muted)),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final document = documents[index];
              final data = document.data();

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.fill(Colors.blue.shade50),
                    child: Icon(
                      Icons.person_outline,
                      color: AppTheme.ink(Colors.blue),
                    ),
                  ),
                  title: Text(
                    data['displayName']?.toString() ?? tx('Unknown Applicant'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['designation']?.toString() ??
                              tx('Designation unavailable'),
                        ),
                        Text(
                          data['department']?.toString() ??
                              tx('Department unavailable'),
                        ),
                        Text(
                          '${AdminRole.fromCode(data['requestedRole']?.toString() ?? '')?.label ?? 'Role not given'}'
                          ' · ${data['district'] ?? 'District not given'}'
                          '${(data['talukaOrMunicipalArea'] ?? '').toString().isEmpty ? '' : ', ${data['talukaOrMunicipalArea']}'}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tx('● Pending Review'),
                          style: TextStyle(
                            color: AppTheme.ink(Colors.orange),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ApplicationReviewDetailScreen(
                          applicationId: document.id,
                          application: data,
                          reviewer: account,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ============================================================
// APPLICATION REVIEW DETAILS
// ============================================================

class ApplicationReviewDetailScreen extends StatefulWidget {
  final String applicationId;
  final Map<String, dynamic> application;
  final OfficialAccountModel reviewer;

  const ApplicationReviewDetailScreen({
    super.key,
    required this.applicationId,
    required this.application,
    required this.reviewer,
  });

  @override
  State<ApplicationReviewDetailScreen> createState() =>
      _ApplicationReviewDetailScreenState();
}

class _ApplicationReviewDetailScreenState
    extends State<ApplicationReviewDetailScreen> {
  String? _selectedDistrict;
  final _remarksController = TextEditingController();

  AdminRole? _selectedRole;

  bool _processing = false;

  late final List<AdminRole> _assignableRoles = AdminRole.values.where((role) {
    return !OfficialAccountModel.reservedRoles.contains(role);
  }).toList();

  String _roleLabel(AdminRole? role) {
    if (role == null) {
      return 'Unknown Role';
    }

    return role.label;
  }

  @override
  void initState() {
    super.initState();

    final requestedRole = widget.application['requestedRole']?.toString() ?? '';

    _selectedRole = AdminRole.fromCode(requestedRole);

    _selectedDistrict = DistrictScope.fromName(
      widget.application['scopeId']?.toString() ??
          widget.application['district']?.toString() ??
          '',
    );
  }

  /// Only the State Administrator may change the role or district asked
  /// for; other approvers approve or reject it as it is.
  bool get _canEdit => widget.reviewer.isStateAdministrator;

  late final OfficialArea? _requestedArea = OfficialArea.fromJson(
    widget.application['requestedArea'],
  );

  /// The area asked for goes with the role asked for.
  OfficialArea? get _assignedArea =>
      _selectedRole?.code == widget.application['requestedRole']
      ? _requestedArea
      : null;

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  // ==========================================================
  // APPROVE APPLICATION
  // ==========================================================

  Future<void> _approveApplication() async {
    if (_selectedRole == null) {
      _showMessage(tx('Please select an administrator role.'));
      return;
    }

    if (_selectedDistrict == null) {
      _showMessage(tx('Please select the assigned district.'));
      return;
    }

    final reviewer = FirebaseAuth.instance.currentUser;

    if (reviewer == null) {
      _showMessage(tx('Please sign in again.'));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(tx('Approve Application?')),
          content: Text(
            'You are assigning ${_roleLabel(_selectedRole)} '
            'to ${widget.application['displayName'] ?? 'this applicant'}.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tx('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(tx('Confirm Approval')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      final firestore = FirebaseFirestore.instance;

      final applicationRef = firestore
          .collection('official_applications')
          .doc(widget.applicationId);

      final officialRef = firestore
          .collection('official_accounts')
          .doc(widget.applicationId);

      final scopeId = _selectedDistrict!;
      final role = _selectedRole!;

      final current = await applicationRef.get();
      if (current.data()?['status'] != 'pending') {
        throw Exception('This application has already been reviewed.');
      }
      final applicationData = current.data()!;
      final area = _assignedArea;
      final batch = firestore.batch();

      batch.set(officialRef, {
        'displayName':
            applicationData['displayName'] ?? tx('Authorized official'),
        'designation': applicationData['designation'],
        'status': 'active',
        'roles': [role.code],
        'scopeIds': [scopeId],
        'area': area?.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': reviewer.uid,
        'applicationId': widget.applicationId,
      });

      final auditRef = firestore.collection('audit_logs').doc();

      batch.update(applicationRef, {
        'status': 'approved',
        'assignedRole': role.code,
        'assignedScopeIds': [scopeId],
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': reviewer.uid,
        'reviewRemarks': _remarksController.text.trim(),
        'updatedBy': reviewer.uid,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastAuditId': auditRef.id,
      });

      batch.set(auditRef, {
        'entityType': 'official_applications',
        'entityId': widget.applicationId,
        'action': 'application_approved',
        'performedBy': reviewer.uid,
        'scopeId': scopeId,
        'reason': null,
        'details': {'role': role.code, 'area': ?area?.name},
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Complaints from this area now reach the new official first.
      if (area != null) {
        final indexRef = firestore
            .collection('area_officials')
            .doc(area.indexKey);
        final index = await indexRef.get();
        final uids = List<String>.from(
          index.data()?['uids'] as List? ?? const [],
        );
        batch.set(indexRef, {
          'uids': [...uids, widget.applicationId],
          'lastAddedUid': widget.applicationId,
          'updatedBy': reviewer.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('Application approved successfully.')),
          backgroundColor: AppTheme.fill(Colors.green),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  // ==========================================================
  // REJECT APPLICATION
  // ==========================================================

  Future<void> _rejectApplication() async {
    if (_remarksController.text.trim().isEmpty) {
      _showMessage(tx('Please enter a reason for rejection.'));
      return;
    }

    final reviewer = FirebaseAuth.instance.currentUser;

    if (reviewer == null) {
      _showMessage(tx('Please sign in again.'));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(tx('Reject Application?')),
          content: Text(
            tx('Are you sure you want to reject this application?'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tx('Cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.fill(Colors.red),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(tx('Reject')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      final applicationRef = FirebaseFirestore.instance
          .collection('official_applications')
          .doc(widget.applicationId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(applicationRef);

        if (!snapshot.exists) {
          throw Exception('Application does not exist.');
        }

        if (snapshot.data()?['status'] != 'pending') {
          throw Exception('This application has already been reviewed.');
        }

        final auditRef = FirebaseFirestore.instance
            .collection('audit_logs')
            .doc();

        transaction.update(applicationRef, {
          'status': 'rejected',
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': reviewer.uid,
          'reviewRemarks': _remarksController.text.trim(),
          'updatedBy': reviewer.uid,
          'updatedAt': FieldValue.serverTimestamp(),
          'lastAuditId': auditRef.id,
        });

        transaction.set(auditRef, {
          'entityType': 'official_applications',
          'entityId': widget.applicationId,
          'action': 'application_rejected',
          'performedBy': reviewer.uid,
          'scopeId': null,
          'reason': _remarksController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('Application rejected successfully.')),
          backgroundColor: AppTheme.fill(Colors.red),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  // ==========================================================
  // HELPER METHODS
  // ==========================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _detail(String title, dynamic value) {
    final displayValue = value?.toString().trim() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              title,
              style: TextStyle(color: AppTheme.ink(AppTheme.muted)),
            ),
          ),
          Expanded(
            child: Text(
              displayValue.isEmpty ? tx('Not provided') : displayValue,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD SCREEN
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final application = widget.application;

    return Scaffold(
      appBar: AppBar(title: Text(tx('Review Application'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            tx('Applicant Information'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _detail('Full Name', application['displayName']),
                  _detail('Email', application['email']),
                  _detail('Phone', application['phoneNumber']),
                  _detail('Department', application['department']),
                  _detail('Designation', application['designation']),
                  _detail('Employee ID', application['employeeId']),
                  _detail('Requested Role', application['requestedRole']),
                  _detail('Scope Type', application['scopeType']),
                  _detail('District', application['district']),
                  _detail(
                    'Area',
                    _requestedArea?.name ??
                        application['talukaOrMunicipalArea'],
                  ),
                  _detail(
                    'Additional Information',
                    application['additionalInfo'],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          Text(
            tx('Administrator Approval'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Text(
            _canEdit
                ? tx(
                    'If you change the role, set the area afterwards in '
                    'Official Accounts.',
                  )
                : 'You approve the role, district and area the applicant '
                      'asked for. Only the State Administrator can change them.',
            style: TextStyle(color: AppTheme.ink(AppTheme.muted)),
          ),

          const SizedBox(height: 16),

          DropdownButtonFormField<AdminRole>(
            value: _selectedRole,
            decoration: InputDecoration(
              labelText: tx('Assign Official Role'),
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.admin_panel_settings),
            ),
            items: _assignableRoles.map((role) {
              return DropdownMenuItem<AdminRole>(
                value: role,
                child: Text(_roleLabel(role)),
              );
            }).toList(),
            onChanged: _processing || !_canEdit
                ? null
                : (value) {
                    setState(() {
                      _selectedRole = value;
                    });
                  },
          ),

          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            initialValue: _selectedDistrict,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tx('Assigned District'),
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: DistrictScope.districts
                .map(
                  (district) => DropdownMenuItem<String>(
                    value: district,
                    child: Text(district),
                  ),
                )
                .toList(),
            onChanged: _processing || !_canEdit
                ? null
                : (value) => setState(() => _selectedDistrict = value),
          ),

          const SizedBox(height: 16),

          TextField(
            controller: _remarksController,
            enabled: !_processing,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tx('Review Remarks'),
              hintText: tx('Enter approval or rejection remarks'),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _processing ? null : _approveApplication,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(tx('Approve Application')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.fill(Colors.green),
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _processing ? null : _rejectApplication,
              icon: const Icon(Icons.cancel_outlined),
              label: Text(tx('Reject Application')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.ink(Colors.red),
              ),
            ),
          ),

          if (_processing) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
