import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/strings.dart';

import '../widgets/admin_feedback_state.dart';

/// Read-only list of recorded administrative actions, newest first.
class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  static const Map<String, String> entityLabels = {
    'official_accounts': 'Official accounts',
    'official_applications': 'Applications',
    'dam_measurement': 'Dam measurements',
    'dams': 'Dams',
    'water_supply_schedules': 'Water schedules',
    'announcements': 'Announcements',
    'tanker_operators': 'Tanker operators',
    'tankers': 'Tankers',
    'complaints': 'Complaints',
    'video_submissions': 'Project videos',
    'feedback': 'Feedback',
  };

  final _format = DateFormat('d MMM yyyy, h:mm a');
  final _stream = FirebaseFirestore.instance
      .collection('audit_logs')
      .orderBy('createdAt', descending: true)
      .limit(300)
      .snapshots();

  String? _entityFilter;
  final Map<String, String> _names = {};

  // Officials' names, loaded once per user ID for display.
  Future<String> _nameFor(String uid) async {
    if (_names.containsKey(uid)) return _names[uid]!;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('official_accounts')
          .doc(uid)
          .get();
      final name = snapshot.data()?['displayName']?.toString();
      _names[uid] = (name == null || name.isEmpty) ? uid : name;
    } catch (_) {
      _names[uid] = uid;
    }
    return _names[uid]!;
  }

  String _actionLabel(String action) {
    final words = action.replaceAll('_', ' ');
    return words.isEmpty ? action : words[0].toUpperCase() + words.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('Audit History'))),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(tx('All')),
                    selected: _entityFilter == null,
                    onSelected: (_) => setState(() => _entityFilter = null),
                  ),
                ),
                for (final entry in entityLabels.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _entityFilter == entry.key,
                      onSelected: (_) =>
                          setState(() => _entityFilter = entry.key),
                    ),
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
                    title: tx('Unable to load audit history'),
                    message: tx(
                      'Only the administrators can view audit history.',
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final entries = snapshot.data!.docs
                    .map((d) => d.data())
                    .where(
                      (d) =>
                          _entityFilter == null ||
                          d['entityType'] == _entityFilter,
                    )
                    .toList();

                if (entries.isEmpty) {
                  return AdminFeedbackState(
                    icon: Icons.history,
                    title: tx('No recorded actions'),
                    message: tx(
                      'Approvals, verifications, edits and other official '
                      'actions will be listed here.',
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final created = entry['createdAt'];
                    final when = created is Timestamp
                        ? _format.format(created.toDate())
                        : 'Pending';
                    final type = entry['entityType']?.toString() ?? '';
                    final reason = entry['reason']?.toString();
                    final scope = entry['scopeId']?.toString();

                    return ListTile(
                      leading: const Icon(Icons.history_edu),
                      title: Text(
                        _actionLabel(entry['action']?.toString() ?? ''),
                      ),
                      subtitle: FutureBuilder<String>(
                        future: _nameFor(
                          entry['performedBy']?.toString() ?? '',
                        ),
                        builder: (context, name) => Text(
                          [
                            '${entityLabels[type] ?? type} · ${entry['entityId']}',
                            'By ${name.data ?? '…'} · $when',
                            if (scope != null && scope.isNotEmpty)
                              'Area: $scope',
                            if (reason != null && reason.isNotEmpty)
                              'Reason: $reason',
                          ].join('\n'),
                        ),
                      ),
                      isThreeLine: true,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
