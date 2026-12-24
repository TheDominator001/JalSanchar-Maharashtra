import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/strings.dart';

/// In-app notifications for the signed-in user (citizen, operator or
/// official). Notifications are written by officials alongside the change
/// they describe; only the recipient can read them.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static Stream<int> watchUnreadCount() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Stream.value(0);
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('recipientUid', isEqualTo: uid)
        .snapshots()
        .map((s) => s.docs.where((d) => d.data()['readAt'] == null).length)
        .handleError((_) => 0);
  }

  IconData _icon(String? category) => switch (category) {
    'water_request' => Icons.local_shipping_outlined,
    'complaint' => Icons.report_problem_outlined,
    'tanker_operator' => Icons.storefront_outlined,
    'video_submission' => Icons.video_library_outlined,
    'account' => Icons.badge_outlined,
    _ => Icons.notifications_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final format = DateFormat('d MMM, h:mm a');

    return Scaffold(
      appBar: AppBar(title: Text(tx('Notifications'))),
      body: uid == null
          ? Center(child: Text(tx('Sign in to see your notifications.')))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('notifications')
                  .where('recipientUid', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(tx('Unable to load notifications.')),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final ta = a.data()['createdAt'];
                    final tb = b.data()['createdAt'];
                    if (ta is! Timestamp) return -1;
                    if (tb is! Timestamp) return 1;
                    return tb.compareTo(ta);
                  });
                if (docs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        tx(
                          'No notifications yet. Updates on your requests, '
                          'complaints and applications will appear here.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final d = doc.data();
                    final unread = d['readAt'] == null;
                    final created = d['createdAt'];
                    return Dismissible(
                      key: ValueKey(doc.id),
                      onDismissed: (_) => doc.reference.delete(),
                      child: ListTile(
                        leading: Icon(_icon(d['category']?.toString())),
                        title: Text(
                          d['title']?.toString() ?? '',
                          style: TextStyle(
                            fontWeight: unread
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          '${d['body'] ?? ''}'
                          '${created is Timestamp ? '\n${format.format(created.toDate())}' : ''}',
                        ),
                        isThreeLine: created is Timestamp,
                        trailing: unread
                            ? Icon(
                                Icons.circle,
                                size: 10,
                                color: AppTheme.ink(Colors.blue),
                              )
                            : null,
                        onTap: unread
                            ? () => doc.reference.update({
                                'readAt': FieldValue.serverTimestamp(),
                              })
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
