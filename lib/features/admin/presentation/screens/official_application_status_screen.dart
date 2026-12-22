import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OfficialApplicationStatusScreen extends StatelessWidget {
  const OfficialApplicationStatusScreen({super.key});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      default:
        return Icons.hourglass_top_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in again.')),
      );
    }

    final applicationStream = FirebaseFirestore.instance
        .collection('official_applications')
        .doc(user.uid)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Status'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: applicationStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load your application status.'),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('No registration application was found.'),
            );
          }

          final data = snapshot.data!.data()!;
          final status = data['status']?.toString() ?? 'pending';
          final color = _statusColor(status);

          final submittedAt = data['submittedAt'];
          String submittedDate = 'Date unavailable';

          if (submittedAt is Timestamp) {
            submittedDate = submittedAt
                .toDate()
                .toLocal()
                .toString()
                .split('.')
                .first;
          }

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 30),
              Icon(
                _statusIcon(status),
                size: 76,
                color: color,
              ),
              const SizedBox(height: 20),
              Text(
                status.toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                status.toLowerCase() == 'pending'
                    ? 'Your official registration application is awaiting approval by the office above yours or the State Administrator.'
                    : status.toLowerCase() == 'approved'
                        ? 'Your application has been approved. Please sign in again to access the administrator portal.'
                        : 'Your application was not approved. Please contact the State Administrator for further information.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 30),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Application Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 24),
                      _detail('Name', data['displayName']),
                      _detail('Department', data['department']),
                      _detail('Designation', data['designation']),
                      _detail('Requested Role', data['requestedRole']),
                      _detail('District', data['district']),
                      _detail('Submitted', submittedDate),
                      if (data['reviewRemarks'] != null)
                        _detail('Review Remarks', data['reviewRemarks']),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (status.toLowerCase() == 'pending')
                const Text(
                  'You can keep this screen open. The status will update automatically when the application is reviewed.',
                  textAlign: TextAlign.center,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _detail(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString().isNotEmpty == true
                  ? value.toString()
                  : 'Not provided',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}