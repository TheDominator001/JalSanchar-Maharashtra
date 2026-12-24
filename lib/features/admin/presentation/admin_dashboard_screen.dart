import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../core/l10n/strings.dart';

import '../data/models/official_account_model.dart';
import '../../complaints/data/complaint_repository.dart';
import '../../complaints/presentation/complaints_management_screen.dart';
import '../../info_directory/presentation/info_directory_management_screen.dart';
import '../../privacy/data_requests_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../reports/presentation/reports_screen.dart';
import '../../submissions/presentation/submissions_review_screen.dart';
import '../../tankers/presentation/admin/tanker_management_screen.dart';
import 'screens/audit_log_screen.dart';
import '../data/services/application_approvals.dart';
import 'screens/dam_management_screen.dart';
import 'screens/official_accounts_screen.dart';
import 'screens/measurement_entry_screen.dart';
import 'screens/measurement_verification_screen.dart';
import 'screens/official_application_review_screen.dart';
import 'screens/official_updates_management_screen.dart';
import 'screens/water_schedule_management_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final OfficialAccountModel account;

  const AdminDashboardScreen({super.key, required this.account});

  @override
  Widget build(BuildContext context) {
    final canManageDams = account.canAccess(AdminSection.dams);

    final canManageMeasurements = account.canAccess(AdminSection.measurements);

    final canReviewMeasurements =
        account.isPersonalAdministrator ||
        account.roles.contains(AdminRole.approvingOfficer);

    final isStateAdministrator = account.isStateAdministrator;

    final actions = <_DashboardActionData>[
      if (canManageDams)
        _DashboardActionData(
          icon: Icons.water_rounded,
          title: tx('Dam Management'),
          subtitle: tx('Manage Maharashtra dam directory'),
          onTap: () {
            _navigate(context, DamManagementScreen(account: account));
          },
        ),

      if (canManageMeasurements)
        _DashboardActionData(
          icon: Icons.analytics_outlined,
          title: tx('Dam Measurements'),
          subtitle: tx('Enter official water level and storage readings'),
          onTap: () {
            _navigate(context, MeasurementEntryScreen(account: account));
          },
        ),

      if (account.canAccess(AdminSection.schedules))
        _DashboardActionData(
          icon: Icons.calendar_month_rounded,
          title: tx('Water Schedules'),
          subtitle: tx('Publish water supply and dam release schedules'),
          onTap: () {
            _navigate(context, WaterScheduleManagementScreen(account: account));
          },
        ),

      if (account.canAccess(AdminSection.announcements))
        _DashboardActionData(
          icon: Icons.campaign_rounded,
          title: tx('Announcements and Notices'),
          subtitle: tx('Publish official updates and important notices'),
          onTap: () {
            _navigate(
              context,
              OfficialUpdatesManagementScreen(account: account),
            );
          },
        ),

      if (canReviewMeasurements)
        _DashboardActionData(
          icon: Icons.verified_user_rounded,
          title: tx('Measurement Verification'),
          subtitle: tx('Review submitted reservoir measurements'),
          onTap: () {
            _navigate(context, MeasurementVerificationScreen(account: account));
          },
        ),

      if (ApplicationApprovals.canApprove(account))
        _DashboardActionData(
          icon: Icons.assignment_ind_rounded,
          title: tx('Official Applications'),
          subtitle: isStateAdministrator
              ? tx('Review, approve and reject official registrations')
              : 'Approve officials for the offices below yours',
          onTap: () {
            _navigate(
              context,
              OfficialApplicationReviewScreen(account: account),
            );
          },
        ),

      if (account.canAccess(AdminSection.officialAccounts))
        _DashboardActionData(
          icon: Icons.manage_accounts_rounded,
          title: tx('Official Accounts'),
          subtitle: tx(
            'Suspend, reactivate or change an official\'s role and district',
          ),
          onTap: () {
            _navigate(context, OfficialAccountsScreen(account: account));
          },
        ),

      if (account.canAccess(AdminSection.tankers))
        _DashboardActionData(
          icon: Icons.local_shipping_rounded,
          title: tx('Tanker Sellers'),
          subtitle: isStateAdministrator
              ? tx('View approved tanker operators across districts')
              : 'Approve tanker sellers and register their tankers',
          onTap: () {
            _navigate(context, TankerManagementScreen(account: account));
          },
        ),

      if (account.canAccess(AdminSection.complaints))
        _DashboardActionData(
          icon: Icons.report_problem_rounded,
          title: tx('Complaints'),
          subtitle: tx('Respond to citizen complaints and update their status'),
          badge: ComplaintRepository().watchForOfficial(account).map((list) {
            final now = DateTime.now();
            final fresh = list
                .where((c) => c.status == ComplaintStatus.submitted)
                .length;
            final late = list.where((c) => c.needsAttention(now)).length;
            final parts = [
              if (fresh > 0) '$fresh new',
              if (late > 0) '$late need attention',
            ];
            return parts.isEmpty ? null : parts.join(' · ');
          }),
          onTap: () {
            _navigate(context, ComplaintsManagementScreen(account: account));
          },
        ),

      if (account.canAccess(AdminSection.reports))
        _DashboardActionData(
          icon: Icons.bar_chart_rounded,
          title: tx('Reports and Statistics'),
          subtitle: tx(
            'Requests, deliveries, complaints and operators by area',
          ),
          onTap: () {
            _navigate(context, ReportsScreen(account: account));
          },
        ),

      if (account.canAccess(AdminSection.submissions))
        _DashboardActionData(
          icon: Icons.video_library_rounded,
          title: isStateAdministrator
              ? tx('Videos and Feedback')
              : 'Project Videos',
          subtitle:
              'Review citizen project videos'
              '${isStateAdministrator ? tx(' and app feedback') : ''}',
          onTap: () {
            _navigate(context, SubmissionsReviewScreen(account: account));
          },
        ),

      if (account.isStateAdministrator ||
          (account.isActive &&
              account.roles.contains(AdminRole.districtAdministrator)))
        _DashboardActionData(
          icon: Icons.menu_book_rounded,
          title: tx('Schemes and Help Contacts'),
          subtitle: tx('Publish scheme information and help contacts'),
          onTap: () {
            _navigate(context, InfoDirectoryManagementScreen(account: account));
          },
        ),

      if (account.isStateAdministrator)
        _DashboardActionData(
          icon: Icons.privacy_tip_rounded,
          title: tx('Personal Data Requests'),
          subtitle: tx('Citizens\' requests to access, correct or delete data'),
          onTap: () {
            _navigate(context, const DataRequestsScreen());
          },
        ),

      if (account.canAccess(AdminSection.auditHistory))
        _DashboardActionData(
          icon: Icons.history_rounded,
          title: tx('Audit History'),
          subtitle: tx('Every approval, verification, edit and assignment'),
          onTap: () {
            _navigate(context, const AuditLogScreen());
          },
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(tx('Jal Sanchar Admin')),
        actions: [
          StreamBuilder<int>(
            stream: NotificationsScreen.watchUnreadCount(),
            builder: (context, snapshot) {
              final unread = snapshot.data ?? 0;
              return IconButton(
                tooltip: tx('Notifications'),
                onPressed: () =>
                    _navigate(context, const NotificationsScreen()),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: CircleAvatar(
                child: Text(
                  account.displayName.isNotEmpty
                      ? account.displayName[0].toUpperCase()
                      : 'A',
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              tx('Administration Dashboard'),
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text('Welcome, ${account.displayName}.'),

            const SizedBox(height: 4),

            Text(
              'Role: ${account.primaryRoleLabel}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),

            const SizedBox(height: 28),

            if (ApplicationApprovals.canApprove(account)) ...[
              _buildPendingApplicationsCard(context),
              const SizedBox(height: 24),
            ],

            Text(
              tx('Administration Modules'),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 14),

            if (actions.isEmpty)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    tx(
                      'No administration modules are assigned to this account.',
                    ),
                  ),
                ),
              )
            else
              ...actions.map(
                (action) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _DashboardActionCard(action: action),
                ),
              ),

            const SizedBox(height: 20),

            _buildInformationCard(context),

            const SizedBox(height: 20),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.security_rounded),
                        SizedBox(width: 10),
                        Text(
                          tx('Account security'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 19,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tx(
                        'Access to administration modules depends on your '
                        'official role and assigned jurisdiction. '
                        'Database security rules independently enforce '
                        'these permissions.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // PENDING APPLICATIONS CARD
  // ------------------------------------------------------------

  Widget _buildPendingApplicationsCard(BuildContext context) {
    final pendingApplications =
        ApplicationApprovals.pending(account)?.snapshots() ??
        const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: pendingApplications,
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length;

        return Card(
          clipBehavior: Clip.antiAlias,
          color: AppTheme.fill(Colors.blue.shade50),
          child: InkWell(
            onTap: () {
              _navigate(
                context,
                OfficialApplicationReviewScreen(account: account),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: AppTheme.fill(Colors.blue.shade100),
                    child: Icon(
                      Icons.assignment_ind_rounded,
                      color: AppTheme.ink(Colors.blue),
                      size: 28,
                    ),
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx('Official Applications'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          snapshot.hasError
                              ? tx('Unable to load application count')
                              : count == null
                              ? tx('Loading applications...')
                              : count == 0
                              ? tx('No pending applications')
                              : '$count application(s) awaiting review',
                          style: TextStyle(
                            color: AppTheme.ink(Colors.blue.shade900),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (count != null && count > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.fill(Colors.orange.shade100),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: AppTheme.ink(Colors.deepOrange),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                  const SizedBox(width: 8),

                  const Icon(Icons.arrow_forward_ios_rounded, size: 17),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------
  // NAVIGATION
  // ------------------------------------------------------------

  void _navigate(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  // ------------------------------------------------------------
  // INFORMATION CARD
  // ------------------------------------------------------------

  Widget _buildInformationCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.verified_user_outlined),
                SizedBox(width: 10),
                Text(
                  tx('Publication safeguards'),
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(
              tx(
                'Dam measurements must pass verification before '
                'publication. Only verified and published readings '
                'should become visible to citizens.',
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DASHBOARD ACTION MODEL
// ============================================================

class _DashboardActionData {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Optional live count shown beside the title, such as new complaints.
  final Stream<String?>? badge;

  const _DashboardActionData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });
}

// ============================================================
// DASHBOARD ACTION CARD
// ============================================================

class _DashboardActionCard extends StatelessWidget {
  final _DashboardActionData action;

  const _DashboardActionCard({required this.action});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 12,
        ),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: AppTheme.fill(colors.primaryContainer),
          child: Icon(action.icon, color: AppTheme.ink(colors.primary)),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                action.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (action.badge != null)
              StreamBuilder<String?>(
                stream: action.badge,
                builder: (context, snapshot) {
                  final text = snapshot.data;
                  if (text == null) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.fill(colors.error),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        color: AppTheme.ink(colors.onError),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(action.subtitle),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 17),
        onTap: action.onTap,
      ),
    );
  }
}
