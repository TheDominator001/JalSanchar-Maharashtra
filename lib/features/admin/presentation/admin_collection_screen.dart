import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../core/firebase/firestore_schema.dart';
import '../data/models/official_account_model.dart';
import 'widgets/admin_feedback_state.dart';

class AdminCollectionScreen extends StatelessWidget {
  final AdminSection section;
  final OfficialAccountModel account;

  const AdminCollectionScreen({
    super.key,
    required this.section,
    required this.account,
  });

  String get _collectionName => switch (section) {
        AdminSection.dams => FirestoreCollections.dams,
        AdminSection.measurements => FirestoreCollections.damMeasurements,
        AdminSection.schedules => FirestoreCollections.waterSupplySchedules,
        AdminSection.announcements => FirestoreCollections.announcements,
        AdminSection.complaints => FirestoreCollections.complaints,
        AdminSection.officialAccounts => FirestoreCollections.officialAccounts,
        AdminSection.auditHistory => FirestoreCollections.auditLogs,
        AdminSection.dashboard || _ => '',
      };

  String get _description => switch (section) {
        AdminSection.dams => 'Official dam-master records within your assigned scope.',
        AdminSection.measurements =>
            'Draft, verified, and published dam measurements. Publication remains separate from approval.',
        AdminSection.schedules => 'Area-specific water-supply schedules.',
        AdminSection.announcements => 'Verified public service announcements.',
        AdminSection.complaints => 'Citizen complaints assigned to your administrative scope.',
        AdminSection.officialAccounts =>
            'Provisioned official accounts. Roles can only be assigned by a trusted server-side process.',
        AdminSection.auditHistory => 'Read-only history of official actions.',
        AdminSection.dashboard || _ => '',
      };

  @override
  Widget build(BuildContext context) {
    if (!account.canAccess(section)) {
      return const AdminFeedbackState(
        icon: Icons.lock_outline_rounded,
        title: 'Permission required',
        message: 'Your assigned role does not permit access to this area.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.collection(_collectionName).limit(50).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final permissionDenied = snapshot.error is FirebaseException &&
              (snapshot.error as FirebaseException).code == 'permission-denied';
          return AdminFeedbackState(
            icon: permissionDenied
                ? Icons.lock_outline_rounded
                : Icons.error_outline_rounded,
            title: permissionDenied ? 'Permission denied' : 'Unable to load records',
            message: permissionDenied
                ? 'Your account is not authorized to read these records.'
                : 'The records could not be loaded. Please try again.',
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data!.docs;
        if (documents.isEmpty) {
          return AdminFeedbackState(
            icon: Icons.inbox_outlined,
            title: 'No records available',
            message: 'No ${section.label.toLowerCase()} records are available '
                'for your current scope.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(24),
          itemCount: documents.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return _CollectionHeader(
                title: section.label,
                description: _description,
                count: documents.length,
              );
            }

            final document = documents[index - 1];
            return _RecordCard(document: document, section: section);
          },
        );
      },
    );
  }
}

class _CollectionHeader extends StatelessWidget {
  final String title;
  final String description;
  final int count;

  const _CollectionHeader({
    required this.title,
    required this.description,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(description),
        const SizedBox(height: 12),
        Text('$count recent records', style: const TextStyle(color: Colors.black54)),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> document;
  final AdminSection section;

  const _RecordCard({required this.document, required this.section});

  @override
  Widget build(BuildContext context) {
    final data = document.data();
    final title = _firstText(data, switch (section) {
      AdminSection.dams => ['damName', 'name', 'damId'],
      AdminSection.measurements => ['measurementId', 'damId'],
      AdminSection.schedules => ['title', 'scheduleId', 'scopeId'],
      AdminSection.announcements => ['title', 'announcementId'],
      AdminSection.complaints => ['subject', 'complaintId'],
      AdminSection.officialAccounts => ['displayName', 'email', 'uid'],
      AdminSection.auditHistory => ['action', 'eventType'],
      AdminSection.dashboard || _ => [],
    }) ?? document.id;

    final status = _firstText(
      data,
      ['publicationStatus', 'verificationStatus', 'status'],
    );

    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(_iconFor(section))),
        title: Text(title),
        subtitle: Text('Record ID: ${document.id}'),
        trailing: status == null
            ? null
            : Chip(label: Text(status.replaceAll('_', ' '))),
      ),
    );
  }

  String? _firstText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString();
      if (value != null && value.trim().isNotEmpty) return value;
    }
    return null;
  }

  IconData _iconFor(AdminSection section) => switch (section) {
        AdminSection.dams => Icons.water_rounded,
        AdminSection.measurements => Icons.straighten_rounded,
        AdminSection.schedules => Icons.calendar_month_rounded,
        AdminSection.announcements => Icons.campaign_rounded,
        AdminSection.complaints => Icons.report_problem_rounded,
        AdminSection.officialAccounts => Icons.badge_rounded,
        AdminSection.auditHistory => Icons.history_rounded,
        AdminSection.dashboard || _ => Icons.dashboard_rounded,
      };
}
