import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/strings.dart';

import '../admin/data/services/audited_write_service.dart';
import '../admin/presentation/widgets/admin_dialogs.dart';
import '../admin/presentation/widgets/admin_feedback_state.dart';

/// State Administrator: citizens' requests to access, correct or delete
/// their data (module 32). The administrator handles the request (for
/// example in the Firebase console) and records the outcome here.
class DataRequestsScreen extends StatelessWidget {
  const DataRequestsScreen({super.key});

  Future<void> _record(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    bool completed,
  ) async {
    final note = await AdminDialogs.askText(
      context,
      title: completed ? tx('Mark request completed') : tx('Reject request'),
      label: completed
          ? tx('What was done (shown to the citizen)')
          : 'Reason (shown to the citizen)',
      action: completed ? tx('Completed') : tx('Reject'),
    );
    if (note == null || !context.mounted) return;
    try {
      await AuditedWriteService().write(
        target: doc.reference,
        action: completed ? 'data_request_completed' : 'data_request_rejected',
        reason: note,
        changes: {
          'status': completed ? 'completed' : 'rejected',
          'outcomeNote': note,
        },
      );
      if (context.mounted) {
        AdminDialogs.showMessage(context, 'Outcome recorded.', success: true);
      }
    } catch (e) {
      if (context.mounted) {
        AdminDialogs.showMessage(context, AdminDialogs.describe(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('d MMM yyyy');
    return Scaffold(
      appBar: AppBar(title: Text(tx('Personal Data Requests'))),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('data_requests')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AdminFeedbackState(
              icon: Icons.lock_outline,
              title: tx('Unable to load requests'),
              message: tx('Only the State Administrator can view these.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs.toList()
            ..sort(
              (a, b) => (a.data()['status'] == 'pending' ? 0 : 1).compareTo(
                b.data()['status'] == 'pending' ? 0 : 1,
              ),
            );
          if (docs.isEmpty) {
            return AdminFeedbackState(
              icon: Icons.privacy_tip_outlined,
              title: tx('No requests'),
              message: tx('Citizen data requests will appear here.'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final doc in docs)
                Card(
                  child: ListTile(
                    title: Text(
                      '${doc.data()['requestType']} request · ${doc.data()['status']}',
                    ),
                    subtitle: Text(
                      [
                        'User ID: ${doc.id}',
                        if (doc.data()['createdAt'] is Timestamp)
                          'Received ${format.format((doc.data()['createdAt'] as Timestamp).toDate())}',
                        if (doc.data()['details'] != null)
                          'Details: ${doc.data()['details']}',
                        if (doc.data()['outcomeNote'] != null)
                          'Outcome: ${doc.data()['outcomeNote']}',
                      ].join('\n'),
                    ),
                    isThreeLine: true,
                    trailing: doc.data()['status'] == 'pending'
                        ? PopupMenuButton<bool>(
                            onSelected: (completed) =>
                                _record(context, doc, completed),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: true,
                                child: Text(tx('Mark completed')),
                              ),
                              PopupMenuItem(
                                value: false,
                                child: Text(tx('Reject')),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
