import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/strings.dart';

import '../../../core/scope/district_scope.dart';
import '../../admin/data/models/official_account_model.dart';
import '../../admin/presentation/widgets/admin_dialogs.dart';
import '../../admin/presentation/widgets/admin_feedback_state.dart';
import '../data/complaint_repository.dart';
import 'complaint_media_widgets.dart';

/// Officials review citizen complaints in their area, update the status
/// and reply. The citizen is notified of each change.
class ComplaintsManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const ComplaintsManagementScreen({super.key, required this.account});

  @override
  State<ComplaintsManagementScreen> createState() =>
      _ComplaintsManagementScreenState();
}

class _ComplaintsManagementScreenState
    extends State<ComplaintsManagementScreen> {
  final _repository = ComplaintRepository();
  final _format = DateFormat('d MMM yyyy, h:mm a');

  late final String? _ownDistrict = widget.account.workingDistrict;
  late final OfficialArea? _area = widget.account.complaintArea;
  late final int? _level = ComplaintLevels.forOfficial(widget.account);
  String? _districtFilter;
  ComplaintStatus? _statusFilter;
  bool _attentionOnly = false;
  late Stream<List<Complaint>> _stream;

  /// Active local officials, read only by the State Administrator, to find
  /// complaints from areas that have nobody to handle them.
  Stream<List<OfficialAccountModel>>? _officials;

  @override
  void initState() {
    super.initState();
    _stream = _repository.watchForOfficial(widget.account);
    if (widget.account.isStateAdministrator) {
      _officials = FirebaseFirestore.instance
          .collection('official_accounts')
          .where('status', isEqualTo: 'active')
          .snapshots()
          .map(
            (s) => s.docs
                .map((d) => OfficialAccountModel.fromJson(d.id, d.data()))
                .toList(),
          );
    }
  }

  Future<void> _update(Complaint complaint) async {
    final result = await showDialog<(ComplaintStatus, String)>(
      context: context,
      builder: (_) => _UpdateDialog(complaint: complaint),
    );
    if (result == null || !mounted) return;
    final (status, response) = result;
    try {
      await _repository.updateStatus(complaint, status, response: response);
      if (mounted) {
        AdminDialogs.showMessage(
          context,
          'Complaint updated. The citizen has been notified.',
          success: true,
        );
      }
    } catch (error) {
      if (mounted) {
        AdminDialogs.showMessage(context, AdminDialogs.describe(error));
      }
    }
  }

  /// One-time step for complaints filed before levels existed: only the
  /// citizen could see them until they are sent to their district.
  Future<void> _routeOldComplaints() async {
    try {
      final old = await _repository.findOldComplaints();
      if (!mounted) return;
      if (old.isEmpty) {
        AdminDialogs.showMessage(
          context,
          'There are no older complaints to send.',
          success: true,
        );
        return;
      }
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tx('Send older complaints to districts?')),
          content: Text(
            '${old.length} complaint${old.length == 1 ? tx(' was') : 's were'} '
            'filed before complaints went to the Gram Panchayat or ward '
            'first. Officials cannot see them yet.\n\n'
            'Each will go to its district office now, and to you after '
            '${ComplaintLevels.stepDays} days if it is still open. Only '
            'this routing changes, and each change is recorded in the '
            'audit history.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(tx('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(tx('Send')),
            ),
          ],
        ),
      );
      if (ok != true) return;
      var done = 0;
      for (final c in old) {
        await _repository.sendOldComplaintToDistrict(c);
        done++;
      }
      if (!mounted) return;
      AdminDialogs.showMessage(
        context,
        '$done older complaint${done == 1 ? '' : 's'} sent to the district '
        'offices.',
        success: true,
      );
      setState(() => _stream = _repository.watchForOfficial(widget.account));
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
        title: Text(tx('Complaints')),
        actions: [
          if (widget.account.isStateAdministrator)
            IconButton(
              tooltip: tx('Send older complaints to districts'),
              icon: const Icon(Icons.move_up_rounded),
              onPressed: _routeOldComplaints,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                if (_ownDistrict == null)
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
                          (d) => DropdownMenuItem<String?>(
                            value: d,
                            child: Text(d),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _districtFilter = v),
                    ),
                  )
                else
                  Expanded(
                    child: Text(
                      _area == null
                          ? 'District: $_ownDistrict'
                          : '${_areaKind(_area)}: '
                                '${_area.name}, $_ownDistrict',
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<ComplaintStatus?>(
                    initialValue: _statusFilter,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tx('Status'),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<ComplaintStatus?>(
                        value: null,
                        child: Text(tx('All')),
                      ),
                      ...ComplaintStatus.values.map(
                        (s) => DropdownMenuItem<ComplaintStatus?>(
                          value: s,
                          child: Text(s.label),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _statusFilter = v),
                  ),
                ),
              ],
            ),
          ),
          if (_level != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _LevelNote(level: _level),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                avatar: const Icon(Icons.priority_high_rounded, size: 18),
                label: Text(
                  widget.account.isStateAdministrator
                      ? 'Needs attention: open ${Complaint.overdueDays} '
                            'days or more, not opened in '
                            '${Complaint.unopenedDays} days, or no official'
                      : 'Needs attention: open ${Complaint.overdueDays} '
                            'days or more, or not opened in '
                            '${Complaint.unopenedDays} days',
                  style: const TextStyle(fontSize: 15),
                ),
                selected: _attentionOnly,
                onSelected: (v) => setState(() => _attentionOnly = v),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OfficialAccountModel>>(
              stream: _officials,
              builder: (context, officialsSnapshot) =>
                  StreamBuilder<List<Complaint>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      final officials = officialsSnapshot.data;
                      final now = DateTime.now();
                      bool orphan(Complaint c) =>
                          officials != null &&
                          c.status.isOpen &&
                          !complaintHasHandler(c, officials);
                      if (snapshot.hasError) {
                        return AdminFeedbackState(
                          icon: Icons.lock_outline,
                          title: tx('Unable to load complaints'),
                          message: tx('Check your connection and permissions.'),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final complaints = snapshot.data!
                          .where(
                            (c) =>
                                _districtFilter == null ||
                                c.scopeId == _districtFilter,
                          )
                          .where(
                            (c) =>
                                _statusFilter == null ||
                                c.status == _statusFilter,
                          )
                          .where(
                            (c) =>
                                !_attentionOnly ||
                                c.needsAttention(now) ||
                                orphan(c),
                          )
                          .toList();

                      if (complaints.isEmpty) {
                        return AdminFeedbackState(
                          icon: Icons.inbox_outlined,
                          title: tx('No complaints'),
                          message: tx(
                            'Complaints submitted by citizens in this area will '
                            'appear here.',
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: complaints.length,
                        itemBuilder: (context, index) {
                          final c = complaints[index];
                          return _card(c, now, noOfficial: orphan(c));
                        },
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }

  static String _areaKind(OfficialArea area) => switch (area.type) {
    OfficialArea.taluka => 'Taluka',
    OfficialArea.urbanBody => 'City',
    OfficialArea.gramPanchayat => 'Gram Panchayat',
    _ => 'Ward',
  };

  Widget _card(Complaint complaint, DateTime now, {bool noOfficial = false}) {
    final level = _level;
    final reached = complaint.currentLevel(now);
    final next = reached + 1;
    final nextAt = complaint.status.isOpen && next <= ComplaintLevels.state
        ? complaint.reachesLevelAt(next)
        : null;
    final route = complaint.firstLevel == null
        ? null
        : [
            if (level != null && complaint.escalatedTo(level))
              'Came up from ${complaint.levelName(complaint.firstLevel!)}',
            if (complaint.status.isOpen)
              'Now with ${complaint.levelName(reached)}',
            if (nextAt != null)
              'Goes to ${complaint.levelName(next)} on '
                  '${DateFormat('d MMM').format(nextAt)}',
          ].join(' · ');
    final flags = [
      if (noOfficial) 'No official assigned for this area',
      if (complaint.isOverdue(now))
        'Open for ${complaint.ageInDays(now)} days'
      else if (complaint.isUnopened(now))
        'Not opened for ${complaint.ageInDays(now)} days',
    ];
    final color = switch (complaint.status) {
      ComplaintStatus.submitted => Colors.orange,
      ComplaintStatus.inProgress => Colors.blue,
      ComplaintStatus.resolved => Colors.green,
      ComplaintStatus.rejected || ComplaintStatus.closed => Colors.grey,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _update(complaint),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${complaint.referenceNumber} · ${complaint.category.label}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Chip(
                    label: Text(complaint.status.label),
                    labelStyle: TextStyle(color: AppTheme.ink(color)),
                    side: BorderSide(color: AppTheme.line(color)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Text('${complaint.locationText}, ${complaint.scopeId}'),
              if (route != null && route.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 16,
                        color: AppTheme.ink(Colors.indigo),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          route,
                          style: TextStyle(
                            color: AppTheme.ink(Colors.indigo),
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              for (final flag in flags)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppTheme.ink(Colors.red),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          flag,
                          style: TextStyle(
                            color: AppTheme.ink(Colors.red),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Text(complaint.description),
              const SizedBox(height: 4),
              Text(
                [
                  if (complaint.isVoiceComplaint) 'Voice complaint',
                  if (complaint.createdAt != null)
                    _format.format(complaint.createdAt!),
                ].join(' · '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (complaint.attachments.isNotEmpty) ...[
                const SizedBox(height: 8),
                ComplaintAttachments(
                  complaint: complaint,
                  repository: ComplaintRepository(),
                ),
              ],
              if (complaint.officialResponse != null) ...[
                const Divider(),
                Text('Response: ${complaint.officialResponse}'),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _update(complaint),
                  child: Text(tx('Update or reply')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  final Complaint complaint;

  const _UpdateDialog({required this.complaint});

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  late ComplaintStatus _status =
      widget.complaint.status == ComplaintStatus.submitted
      ? ComplaintStatus.inProgress
      : widget.complaint.status;
  final _response = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _response.dispose();
    super.dispose();
  }

  void _submit() {
    if (_status.needsResponse && _response.text.trim().length < 5) {
      setState(() => _error = 'A response is needed to resolve or reject.');
      return;
    }
    Navigator.of(context).pop((_status, _response.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Update ${widget.complaint.referenceNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<ComplaintStatus>(
              initialValue: _status,
              isExpanded: true,
              decoration: InputDecoration(labelText: tx('Status')),
              items: ComplaintStatus.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (v) => setState(() => _status = v ?? _status),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _response,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: InputDecoration(
                labelText: tx('Response to the citizen'),
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tx('Cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(tx('Save'))),
      ],
    );
  }
}

/// Tells the official when complaints reach them.
class _LevelNote extends StatelessWidget {
  final int level;

  const _LevelNote({required this.level});

  @override
  Widget build(BuildContext context) {
    final days = ComplaintLevels.stepDays;
    final text = switch (level) {
      ComplaintLevels.local =>
        'Complaints from your area come to you first. If one is not '
            'solved in $days days it also goes to the taluka or city office.',
      ComplaintLevels.talukaOrCity =>
        'You get complaints from your area $days days after they reach the '
            'Gram Panchayat or ward office, or at once if that office has '
            'no official.',
      ComplaintLevels.district =>
        'You get complaints that are not solved at the lower offices, '
            '$days days after each step, or at once where those offices '
            'have no official.',
      _ =>
        'You get complaints that are still open after the district '
            'office has had them for $days days.',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.indigo.withValues(alpha: 0.07)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: AppTheme.ink(Colors.indigo),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }
}
