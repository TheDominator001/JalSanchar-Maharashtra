import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/strings.dart';

import '../profile/citizen_profile_repository.dart';
import '../profile/profile_screen.dart';

/// Privacy policy and personal-data controls (module 32).
///
/// The policy text is the supplied Jal Sanchar privacy policy, bundled at
/// assets/legal/privacy_policy.md. Until that file is filled in, the
/// screen says the policy is pending rather than showing invented text.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const policyAsset = 'assets/legal/privacy_policy.md';

  Future<String> _policy() async {
    try {
      final text = await rootBundle.loadString(policyAsset);
      final lines = text
          .split('\n')
          .where((l) => !l.trimLeft().startsWith('<!--'))
          .join('\n')
          .trim();
      return lines;
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tx('Privacy')),
          bottom: TabBar(
            tabs: [
              Tab(text: tx('Privacy policy')),
              Tab(text: tx('My data')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            FutureBuilder<String>(
              future: _policy(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final text = snapshot.data!;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (text.isEmpty)
                      Text(
                        tx(
                          'The Jal Sanchar privacy policy has not been published '
                          'in this version of the app yet. Please check again '
                          'after the next update.',
                        ),
                      )
                    else
                      SelectableText(text),
                  ],
                );
              },
            ),
            const _MyData(),
          ],
        ),
      ),
    );
  }
}

class _MyData extends StatefulWidget {
  const _MyData();

  @override
  State<_MyData> createState() => _MyDataState();
}

class _MyDataState extends State<_MyData> {
  final _firestore = FirebaseFirestore.instance;
  Future<Map<String, int>>? _counts;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    final user = _user;
    if (user != null) _counts = _loadCounts(user.uid);
  }

  Future<Map<String, int>> _loadCounts(String uid) async {
    Future<int> count(String collection, String field) async {
      try {
        final result = await _firestore
            .collection(collection)
            .where(field, isEqualTo: uid)
            .count()
            .get();
        return result.count ?? 0;
      } catch (_) {
        return 0;
      }
    }

    return {
      'Complaints': await count('complaints', 'userId'),
      'Feedback': await count('feedback', 'userId'),
      'Project videos': await count('video_submissions', 'submittedBy'),
    };
  }

  Future<void> _request(String type) async {
    final user = _user!;
    final details = TextEditingController();
    final label = switch (type) {
      'access' => 'a copy of my data',
      'correction' => 'a correction',
      _ => 'deletion of my data',
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Request $label'),
        content: TextField(
          controller: details,
          maxLength: 1000,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: tx('Details (optional)'),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tx('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tx('Send request')),
          ),
        ],
      ),
    );
    final text = details.text.trim();
    details.dispose();
    if (ok != true || !mounted) return;
    try {
      await _firestore.collection('data_requests').doc(user.uid).set({
        'requestType': type,
        'details': text.isEmpty ? null : text,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tx('Request sent to the Jal Sanchar administrator.')),
            backgroundColor: AppTheme.fill(Colors.green),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tx(
                'You already have a request in progress. Please wait for it '
                'to be completed.',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteProfile() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tx('Delete your profile?')),
        content: Text(
          tx(
            'Your saved name and address are deleted now. Complaints and other '
            'records you submitted are kept for official records; ask for their '
            'deletion with a deletion request.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tx('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tx('Delete profile')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await CitizenProfileRepository().delete(_user!.uid);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tx('Profile deleted.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            tx(
              'You are not signed in, so Jal Sanchar holds no account data for '
              'you. Your selected area is stored only on this phone.',
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Signed in as ${user.phoneNumber ?? user.email ?? 'this account'}',
        ),
        const SizedBox(height: 12),
        FutureBuilder<Map<String, int>>(
          future: _counts,
          builder: (context, snapshot) {
            final counts = snapshot.data;
            if (counts == null) return const LinearProgressIndicator();
            return Card(
              child: Column(
                children: [
                  for (final e in counts.entries)
                    ListTile(title: Text(e.key), trailing: Text('${e.value}')),
                ],
              ),
            );
          },
        ),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _firestore
              .collection('data_requests')
              .doc(user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data();
            if (data == null) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: Text(
                  'Your ${data['requestType']} request: ${data['status']}',
                ),
                subtitle: data['outcomeNote'] == null
                    ? null
                    : Text('${data['outcomeNote']}'),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: Text(tx('My account')),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.download_outlined),
          title: Text(tx('Request a copy of my data')),
          onTap: () => _request('access'),
        ),
        ListTile(
          leading: const Icon(Icons.fact_check_outlined),
          title: Text(tx('Request a correction')),
          onTap: () => _request('correction'),
        ),
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: Text(tx('Request deletion of my data')),
          onTap: () => _request('deletion'),
        ),
        ListTile(
          leading: const Icon(Icons.person_remove_outlined),
          title: Text(tx('Delete any saved profile now')),
          onTap: _deleteProfile,
        ),
      ],
    );
  }
}
