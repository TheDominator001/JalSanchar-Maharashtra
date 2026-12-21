import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../admin/data/models/official_account_model.dart';
import '../../admin/presentation/widgets/admin_feedback_state.dart';
import '../data/report_summary.dart';

/// Area-based statistics for complaints and approved tanker sellers,
/// computed from live records the official is allowed to read.
class ReportsScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const ReportsScreen({super.key, required this.account});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const _limit = 2000;
  late Future<ReportSummary> _future = _load();

  String? get _district => widget.account.workingDistrict;

  Future<List<Map<String, dynamic>>> _fetch(String collection) async {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection(
      collection,
    );
    if (_district != null) {
      query = query.where('scopeId', isEqualTo: _district);
    }
    final snapshot = await query.limit(_limit).get();
    return snapshot.docs.map((d) => d.data()).toList();
  }

  Future<ReportSummary> _load() async {
    final results = await Future.wait([
      _fetch('complaints'),
      _fetch('tanker_operators'),
      _fetch('tankers'),
    ]);
    return ReportSummary.compute(
      complaints: results[0],
      operators: results[1],
      tankers: results[2],
      truncated: results.any((r) => r.length >= _limit),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports and Statistics'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _future = _load()),
          ),
        ],
      ),
      body: FutureBuilder<ReportSummary>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AdminFeedbackState(
              icon: Icons.lock_outline,
              title: 'Unable to load reports',
              message: 'Check your connection and permissions.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final r = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                _district == null
                    ? 'All of Maharashtra'
                    : '$_district district',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                'Live figures from Jal Sanchar records.'
                '${r.truncated ? ' Based on the latest $_limit records of each type.' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              _section('Complaints', [
                _stat('Total', r.complaintsTotal),
                _stat('Open', r.complaintsOpen),
                _stat('Resolved', r.complaintsResolved),
              ]),
              if (r.complaintsTotal > 0)
                _progress('Resolved', r.complaintsResolved, r.complaintsTotal),
              if (r.complaintsByCategory.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final entry in r.complaintsByCategory.entries)
                  Text('${entry.key}: ${entry.value}'),
              ],
              const SizedBox(height: 20),
              _section('Tanker sellers and vehicles', [
                _stat('Government', r.operatorsGovernment),
                _stat('Approved private', r.operatorsPrivateVerified),
                _stat('Awaiting approval', r.operatorsPending),
                _stat('Suspended', r.operatorsSuspended),
                _stat('Active tankers', r.tankersActive),
              ]),
              if (r.tankerCapacityLitres > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Total active tanker capacity: '
                    '${r.tankerCapacityLitres} litres',
                  ),
                ),
              if (_district == null && r.byDistrict.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'By district',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Table(
                  columnWidths: const {0: FlexColumnWidth(2)},
                  children: [
                    const TableRow(
                      children: [
                        Text(
                          'District',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Approved sellers',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Open complaints',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    for (final row in r.byDistrict)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(row.district),
                          ),
                          Text('${row.approvedSellers}'),
                          Text('${row.openComplaints}'),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _section(String title, List<Widget> stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: stats),
      ],
    );
  }

  Widget _stat(String label, int value) {
    return SizedBox(
      width: 150,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progress(String label, int done, int total) {
    final ratio = total == 0 ? 0.0 : done / total;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ${(ratio * 100).toStringAsFixed(0)}%'),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: ratio, minHeight: 8),
        ],
      ),
    );
  }
}
