import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../admin/data/models/official_account_model.dart';
import '../../admin/data/services/audited_write_service.dart';
import '../../admin/presentation/widgets/admin_dialogs.dart';
import '../../admin/presentation/widgets/admin_feedback_state.dart';

/// Reviews citizens' rural water supply project videos (State
/// Administrator and district administrators) and app feedback (State
/// Administrator only).
class SubmissionsReviewScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const SubmissionsReviewScreen({super.key, required this.account});

  @override
  State<SubmissionsReviewScreen> createState() =>
      _SubmissionsReviewScreenState();
}

class _SubmissionsReviewScreenState extends State<SubmissionsReviewScreen> {
  final _writer = AuditedWriteService();
  final _format = DateFormat('d MMM yyyy');
  final _firestore = FirebaseFirestore.instance;

  late final String? _district = widget.account.workingDistrict;
  late final bool _canSeeFeedback = widget.account.isStateAdministrator;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _videos =
      (_district == null
              ? _firestore.collection('video_submissions')
              : _firestore
                    .collection('video_submissions')
                    .where('scopeId', isEqualTo: _district))
          .snapshots();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _feedback = _firestore
      .collection('feedback')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots();

  String _date(Object? value) =>
      value is Timestamp ? _format.format(value.toDate()) : '';

  Future<void> _reviewVideo(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    bool approve,
  ) async {
    final data = doc.data();
    final note = await AdminDialogs.askText(
      context,
      title: approve ? 'Approve video' : 'Reject video',
      label: approve ? 'Note (optional)' : 'Reason shown to the citizen',
      action: approve ? 'Approve' : 'Reject',
      optional: approve,
    );
    if (note == null || !mounted) return;
    await _run(
      () => _writer.write(
        target: doc.reference,
        action: approve ? 'video_approved' : 'video_rejected',
        scopeId: data['scopeId']?.toString(),
        reason: note,
        changes: {
          'reviewStatus': approve ? 'approved' : 'rejected',
          'reviewNote': note.isEmpty ? null : note,
          'reviewedBy': _writer.currentUid,
          'reviewedAt': FieldValue.serverTimestamp(),
        },
        notify: NotificationDraft(
          recipientUid: data['submittedBy']?.toString() ?? '',
          title: approve
              ? 'Project video approved'
              : 'Project video not approved',
          body: approve
              ? 'Your video for ${data['village']} has been approved.'
              : 'Your video for ${data['village']} was not approved: $note',
          category: 'video_submission',
          refId: doc.id,
        ),
      ),
      approve ? 'Video approved.' : 'Video rejected.',
    );
  }

  Future<void> _reviewFeedback(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final note = await AdminDialogs.askText(
      context,
      title: 'Mark feedback reviewed',
      label: 'Internal note (optional)',
      action: 'Mark reviewed',
      optional: true,
    );
    if (note == null || !mounted) return;
    await _run(
      () => _writer.write(
        target: doc.reference,
        action: 'feedback_reviewed',
        reason: note,
        changes: {
          'reviewStatus': 'reviewed',
          'reviewNote': note.isEmpty ? null : note,
          'reviewedBy': _writer.currentUid,
          'reviewedAt': FieldValue.serverTimestamp(),
        },
      ),
      'Feedback marked as reviewed.',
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

  Widget _videosTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _videos,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error();
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final pa = a.data()['reviewStatus'] == 'pending' ? 0 : 1;
            final pb = b.data()['reviewStatus'] == 'pending' ? 0 : 1;
            return pa.compareTo(pb);
          });
        if (docs.isEmpty) {
          return const AdminFeedbackState(
            icon: Icons.video_library_outlined,
            title: 'No project videos',
            message: 'Videos submitted by citizens will appear here.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final d = doc.data();
            final status = d['reviewStatus']?.toString() ?? 'pending';
            final url = d['videoUrl']?.toString() ?? '';
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${d['village']}, ${d['taluka']}, ${d['scopeId']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if ((d['colony']?.toString() ?? '').isNotEmpty)
                      Text('Colony: ${d['colony']}'),
                    Text(
                      'By ${d['submitterName']} · ${_date(d['createdAt'])} · '
                      '${status[0].toUpperCase()}${status.substring(1)}',
                    ),
                    if ((d['remarks']?.toString() ?? '').isNotEmpty)
                      Text('Remarks: ${d['remarks']}'),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: url));
                        AdminDialogs.showMessage(context, 'Video link copied.');
                      },
                      child: Text(
                        url,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    if (status == 'pending')
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _reviewVideo(doc, false),
                            child: const Text('Reject'),
                          ),
                          FilledButton.tonal(
                            onPressed: () => _reviewVideo(doc, true),
                            child: const Text('Approve'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _feedbackTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _feedback,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error();
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const AdminFeedbackState(
            icon: Icons.star_outline,
            title: 'No feedback yet',
            message: 'Ratings and comments from citizens will appear here.',
          );
        }
        final ratings = docs
            .map((d) => d.data()['rating'])
            .whereType<num>()
            .toList();
        final average = ratings.isEmpty
            ? 0
            : ratings.reduce((a, b) => a + b) / ratings.length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Average rating ${average.toStringAsFixed(1)} of 5 '
              '(${ratings.length} ratings)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final doc in docs)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text('${doc.data()['rating'] ?? '-'}'),
                  ),
                  title: Text(doc.data()['reason']?.toString() ?? ''),
                  subtitle: Text(
                    '${_date(doc.data()['createdAt'])} · '
                    '${doc.data()['reviewStatus'] == 'reviewed' ? 'Reviewed' : 'New'}',
                  ),
                  trailing: doc.data()['reviewStatus'] == 'reviewed'
                      ? const Icon(Icons.check, color: Colors.green)
                      : TextButton(
                          onPressed: () => _reviewFeedback(doc),
                          child: const Text('Reviewed'),
                        ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _error() => const AdminFeedbackState(
    icon: Icons.lock_outline,
    title: 'Unable to load',
    message: 'Check your connection and permissions.',
  );

  @override
  Widget build(BuildContext context) {
    if (!_canSeeFeedback) {
      return Scaffold(
        appBar: AppBar(title: const Text('Project Videos')),
        body: _videosTab(),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Videos and Feedback'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Project videos'),
              Tab(text: 'Feedback'),
            ],
          ),
        ),
        body: TabBarView(children: [_videosTab(), _feedbackTab()]),
      ),
    );
  }
}
