import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/strings.dart';

import '../../../announcements/data/models/official_update_model.dart';
import '../../../announcements/data/repositories/official_update_repository.dart';
import '../../data/models/official_account_model.dart';
import '../widgets/admin_feedback_state.dart';
import 'official_update_form_screen.dart';

/// Lists the announcements and important notices an official may manage,
/// and lets them create, edit, publish, withdraw and delete drafts.
class OfficialUpdatesManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const OfficialUpdatesManagementScreen({super.key, required this.account});

  @override
  State<OfficialUpdatesManagementScreen> createState() =>
      _OfficialUpdatesManagementScreenState();
}

class _OfficialUpdatesManagementScreenState
    extends State<OfficialUpdatesManagementScreen> {
  final _repository = OfficialUpdateRepository();
  final _dateFormat = DateFormat('d MMM yyyy');

  UpdateStatus? _statusFilter;
  late final Stream<List<OfficialUpdateModel>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _repository.watchForOfficial(
      scopeIds: widget.account.scopeIds,
      isStateAdministrator: widget.account.isStateAdministrator,
    );
  }

  Future<void> _openForm([OfficialUpdateModel? update]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OfficialUpdateFormScreen(account: widget.account, existing: update),
      ),
    );
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tx('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Action failed: $error')));
    }
  }

  Future<void> _publish(OfficialUpdateModel update) async {
    final ok = await _confirm(
      'Publish ${update.kind.label.toLowerCase()}?',
      'Citizens in ${update.isStatewide ? tx('all districts') : update.scopeId} '
          'will see "${update.title}".',
      'Publish',
    );
    if (!ok) return;

    await _run(
      () => _repository.setStatus(
        updateId: update.id,
        status: UpdateStatus.published,
        uid: widget.account.uid,
      ),
      'Published.',
    );
  }

  Future<void> _withdraw(OfficialUpdateModel update) async {
    final ok = await _confirm(
      'Withdraw ${update.kind.label.toLowerCase()}?',
      'Citizens will no longer see "${update.title}". The record is kept '
          'for history.',
      'Withdraw',
    );
    if (!ok) return;

    await _run(
      () => _repository.setStatus(
        updateId: update.id,
        status: UpdateStatus.withdrawn,
        uid: widget.account.uid,
      ),
      'Withdrawn.',
    );
  }

  Future<void> _deleteDraft(OfficialUpdateModel update) async {
    final ok = await _confirm(
      'Delete draft?',
      '"${update.title}" was never published and will be deleted.',
      'Delete',
    );
    if (!ok) return;

    await _run(() => _repository.deleteDraft(update.id), 'Draft deleted.');
  }

  String _published(OfficialUpdateModel update) {
    final publishedAt = update.publishedAt;
    return publishedAt == null
        ? tx('Not yet published')
        : 'Published ${_dateFormat.format(publishedAt)}';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.account.canAccess(AdminSection.announcements)) {
      return Scaffold(
        appBar: AppBar(title: Text(tx('Announcements and Notices'))),
        body: AdminFeedbackState(
          icon: Icons.lock_outline_rounded,
          title: tx('Permission required'),
          message: tx(
            'Your assigned role does not permit access to '
            'announcements and notices.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tx('Announcements and Notices'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(tx('Add')),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(tx('All')),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                for (final status in UpdateStatus.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(status.label),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OfficialUpdateModel>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AdminFeedbackState(
                    icon: Icons.error_outline_rounded,
                    title: tx('Unable to load updates'),
                    message: '${snapshot.error}',
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final updates = snapshot.data!
                    .where(
                      (update) =>
                          _statusFilter == null ||
                          update.status == _statusFilter,
                    )
                    .toList();

                if (updates.isEmpty) {
                  return AdminFeedbackState(
                    icon: Icons.campaign_outlined,
                    title: tx('Nothing here yet'),
                    message: tx(
                      'No announcements or notices match this view. '
                      'Use Add to publish one.',
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: updates.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final update = updates[index];

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                        onTap: () => _openForm(update),
                        title: Text(
                          update.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${update.kind.label} · ${update.categoryLabel} · '
                          '${update.isStatewide ? tx('State-wide') : update.scopeId}\n'
                          '${_published(update)}\n'
                          'Status: ${update.status.label}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          tooltip: tx('Actions'),
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                _openForm(update);
                              case 'publish':
                                _publish(update);
                              case 'withdraw':
                                _withdraw(update);
                              case 'delete':
                                _deleteDraft(update);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(tx('Edit')),
                            ),
                            if (update.status != UpdateStatus.published)
                              PopupMenuItem(
                                value: 'publish',
                                child: Text(tx('Publish')),
                              ),
                            if (update.status == UpdateStatus.published)
                              PopupMenuItem(
                                value: 'withdraw',
                                child: Text(tx('Withdraw')),
                              ),
                            if (update.status == UpdateStatus.draft)
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(tx('Delete draft')),
                              ),
                          ],
                        ),
                      ),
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
