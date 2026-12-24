import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../data/models/official_account_model.dart';
import '../../data/services/measurement_workflow_service.dart';

class MeasurementVerificationScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const MeasurementVerificationScreen({super.key, required this.account});

  @override
  State<MeasurementVerificationScreen> createState() =>
      _MeasurementVerificationScreenState();
}

class _MeasurementVerificationScreenState
    extends State<MeasurementVerificationScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final MeasurementWorkflowService _workflow = MeasurementWorkflowService();

  bool get _hasGlobalAccess => widget.account.isPersonalAdministrator;

  bool get _canReview =>
      _hasGlobalAccess ||
      widget.account.roles.contains(AdminRole.approvingOfficer);

  bool get _canPublish => _hasGlobalAccess;

  Stream<QuerySnapshot<Map<String, dynamic>>> _recordsStream() {
    final collection = _firestore.collection('dam_measurements');

    const statuses = ['draft', 'pending_publication'];

    if (_hasGlobalAccess) {
      return collection
          .where('publicationStatus', whereIn: statuses)
          .snapshots();
    }

    final scopes = widget.account.scopeIds
        .where((scope) => scope.trim().isNotEmpty && scope != '*')
        .toList();

    if (scopes.isEmpty || scopes.length > 30) {
      return const Stream.empty();
    }

    return collection
        .where('scopeId', whereIn: scopes)
        .where('publicationStatus', whereIn: statuses)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    if (!_canReview) {
      return Scaffold(
        appBar: AppBar(title: Text(tx('Measurement Verification'))),
        body: Center(
          child: Text(tx('You do not have permission to review measurements.')),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tx('Measurement Verification'))),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _recordsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load verification records.\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final records = snapshot.data?.docs ?? [];

          if (records.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_outlined, size: 56),
                  SizedBox(height: 16),
                  Text(
                    tx('No pending measurements.'),
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8),
                  Text(tx('New submissions will appear here.')),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final document = records[index];

              return _MeasurementReviewCard(
                data: document.data(),
                documentId: document.id,
                canPublish: _canPublish,
                onVerify: () => _verify(document.id),
                onReject: () => _reject(document.id),
                onPublish: () => _publish(document.id),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _verify(String measurementId) async {
    final confirmed = await _confirm(
      title: tx('Verify measurement?'),
      message: tx(
        'Confirm that you have checked this measurement and its source.',
      ),
      action: 'Verify',
    );

    if (!confirmed || !mounted) return;

    await _perform(
      () => _workflow.verifyMeasurement(measurementId),
      'Measurement verified successfully.',
    );
  }

  Future<void> _reject(String measurementId) async {
    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(tx('Reject measurement')),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tx('Reason for rejection'),
              hintText: tx('Explain why this measurement is incorrect.'),
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tx('Cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.fill(Colors.red),
              ),
              onPressed: () {
                if (controller.text.trim().length < 5) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        tx('Please enter a reason of at least 5 characters.'),
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: Text(tx('Reject')),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (reason == null || !mounted) return;

    await _perform(
      () => _workflow.rejectMeasurement(
        measurementId: measurementId,
        reason: reason,
      ),
      'Measurement rejected.',
    );
  }

  Future<void> _publish(String measurementId) async {
    final confirmed = await _confirm(
      title: tx('Publish measurement?'),
      message: tx('This verified reading will become available to citizens.'),
      action: 'Publish',
    );

    if (!confirmed || !mounted) return;

    await _perform(
      () => _workflow.publishMeasurement(measurementId),
      'Measurement published successfully.',
    );
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(tx('Cancel')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(action),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _perform(
    Future<void> Function() operation,
    String successMessage,
  ) async {
    try {
      await operation();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError || error is ArgumentError
                ? (error is StateError
                      ? error.message
                      : (error as ArgumentError).message.toString())
                : error.toString(),
          ),
          backgroundColor: AppTheme.fill(Colors.red),
        ),
      );
    }
  }
}

class _MeasurementReviewCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String documentId;
  final bool canPublish;
  final VoidCallback onVerify;
  final VoidCallback onReject;
  final VoidCallback onPublish;

  const _MeasurementReviewCard({
    required this.data,
    required this.documentId,
    required this.canPublish,
    required this.onVerify,
    required this.onReject,
    required this.onPublish,
  });

  String _display(dynamic value, {String suffix = ''}) {
    if (value == null) return 'Not provided';
    return '$value$suffix';
  }

  String _dateText(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is String) {
      date = DateTime.tryParse(value);
    }

    if (date == null) return 'Date unavailable';

    return date.toLocal().toString();
  }

  @override
  Widget build(BuildContext context) {
    final status = data['publicationStatus']?.toString() ?? 'draft';
    final verification = data['verificationStatus']?.toString() ?? 'pending';

    final isDraft = status == 'draft';
    final isAwaitingPublication =
        status == 'pending_publication' && verification == 'verified';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.water_drop_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Dam ID: ${data['damId'] ?? 'Unknown'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                _StatusChip(status: status),
              ],
            ),

            const SizedBox(height: 12),

            Text('Measurement date: ${_dateText(data['measuredAt'])}'),

            const Divider(height: 24),

            _detail(
              'Water level',
              _display(data['waterLevelMeters'], suffix: ' m'),
            ),
            _detail(
              'Live storage',
              _display(data['liveStorageMcm'], suffix: ' MCM'),
            ),
            _detail(
              'Gross storage',
              _display(data['grossStorageMcm'], suffix: ' MCM'),
            ),
            _detail(
              'Storage percentage',
              _display(data['storagePercentage'], suffix: '%'),
            ),
            _detail(
              'Daily rainfall',
              _display(data['dailyRainfallMm'], suffix: ' mm'),
            ),
            _detail(
              'Inflow',
              _display(data['inflowCusecs'], suffix: ' cusecs'),
            ),

            const Divider(height: 24),

            _detail('Submitted by', _display(data['recordedBy'])),
            _detail('Verification', verification),
            _detail('Measurement ID', documentId),

            const SizedBox(height: 16),

            if (isDraft) ...[
              Text(
                tx('Review this submission before verifying or rejecting it.'),
                style: TextStyle(color: AppTheme.ink(AppTheme.muted)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onReject,
                      icon: const Icon(Icons.close),
                      label: Text(tx('Reject')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.ink(Colors.red),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onVerify,
                      icon: const Icon(Icons.verified),
                      label: Text(tx('Verify')),
                    ),
                  ),
                ],
              ),
            ],

            if (isAwaitingPublication) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.fill(Colors.green.withValues(alpha: 0.08)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tx(
                    'Verified successfully. Awaiting state-level publication.',
                  ),
                ),
              ),
              if (canPublish) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onPublish,
                    icon: const Icon(Icons.publish),
                    label: Text(tx('Publish for Citizens')),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppTheme.ink(AppTheme.muted)),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isVerified = status == 'pending_publication';

    return Chip(
      label: Text(
        isVerified ? tx('Verified') : tx('Draft'),
        style: const TextStyle(fontSize: 15),
      ),
      backgroundColor: AppTheme.fill(
        isVerified
            ? Colors.green.withValues(alpha: 0.12)
            : Colors.orange.withValues(alpha: 0.12),
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}
