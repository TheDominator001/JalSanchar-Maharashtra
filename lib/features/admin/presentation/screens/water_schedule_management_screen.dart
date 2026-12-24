import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/strings.dart';

import '../../../water_schedule/data/models/water_schedule_model.dart';
import '../../../water_schedule/data/repositories/water_schedule_repository.dart';
import '../../data/models/official_account_model.dart';
import '../widgets/admin_feedback_state.dart';
import 'water_schedule_form_screen.dart';

/// Lists the water schedules an official may manage, and lets them create,
/// edit, publish, withdraw and delete drafts.
class WaterScheduleManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const WaterScheduleManagementScreen({super.key, required this.account});

  @override
  State<WaterScheduleManagementScreen> createState() =>
      _WaterScheduleManagementScreenState();
}

class _WaterScheduleManagementScreenState
    extends State<WaterScheduleManagementScreen> {
  final _repository = WaterScheduleRepository();
  final _dateFormat = DateFormat('d MMM yyyy');

  ScheduleStatus? _statusFilter;
  late final Stream<List<WaterScheduleModel>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _repository.watchForOfficial(
      scopeIds: widget.account.scopeIds,
      hasGlobalAccess: widget.account.isPersonalAdministrator,
    );
  }

  Future<void> _openForm([WaterScheduleModel? schedule]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WaterScheduleFormScreen(
          account: widget.account,
          existing: schedule,
        ),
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

  Future<void> _publish(WaterScheduleModel schedule) async {
    final ok = await _confirm(
      'Publish schedule?',
      'Citizens in ${schedule.scopeId} will see "${schedule.title}" in their '
          'water supply calendar.',
      'Publish',
    );
    if (!ok) return;

    await _run(
      () => _repository.setStatus(
        scheduleId: schedule.id,
        status: ScheduleStatus.published,
        uid: widget.account.uid,
      ),
      'Schedule published.',
    );
  }

  Future<void> _withdraw(WaterScheduleModel schedule) async {
    final ok = await _confirm(
      'Withdraw schedule?',
      'Citizens will no longer see "${schedule.title}". The record is kept '
          'for history.',
      'Withdraw',
    );
    if (!ok) return;

    await _run(
      () => _repository.setStatus(
        scheduleId: schedule.id,
        status: ScheduleStatus.withdrawn,
        uid: widget.account.uid,
      ),
      'Schedule withdrawn.',
    );
  }

  Future<void> _deleteDraft(WaterScheduleModel schedule) async {
    final ok = await _confirm(
      'Delete draft?',
      '"${schedule.title}" was never published and will be deleted.',
      'Delete',
    );
    if (!ok) return;

    await _run(() => _repository.deleteDraft(schedule.id), 'Draft deleted.');
  }

  String _dateRange(WaterScheduleModel schedule) {
    final start = _dateFormat.format(schedule.effectiveFrom);
    final end = schedule.effectiveTo;

    return end == null
        ? 'From $start (no end date)'
        : '$start to ${_dateFormat.format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.account.canAccess(AdminSection.schedules)) {
      return Scaffold(
        appBar: AppBar(title: Text(tx('Water Schedules'))),
        body: AdminFeedbackState(
          icon: Icons.lock_outline_rounded,
          title: tx('Permission required'),
          message: tx(
            'Your assigned role does not permit access to water '
            'schedules.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tx('Water Schedules'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(tx('Add Schedule')),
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
                for (final status in ScheduleStatus.values) ...[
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
            child: StreamBuilder<List<WaterScheduleModel>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AdminFeedbackState(
                    icon: Icons.error_outline_rounded,
                    title: tx('Unable to load schedules'),
                    message: '${snapshot.error}',
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final schedules = snapshot.data!
                    .where(
                      (schedule) =>
                          _statusFilter == null ||
                          schedule.status == _statusFilter,
                    )
                    .toList();

                if (schedules.isEmpty) {
                  return AdminFeedbackState(
                    icon: Icons.event_busy_rounded,
                    title: tx('No schedules'),
                    message: tx(
                      'No water schedules match this view. Use Add '
                      'Schedule to enter one from an official order.',
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: schedules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final schedule = schedules[index];

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                        onTap: () => _openForm(schedule),
                        title: Text(
                          schedule.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${schedule.type.label} · ${schedule.scopeId}\n'
                          '${_dateRange(schedule)}\n'
                          'Status: ${schedule.status.label}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          tooltip: tx('Schedule actions'),
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                _openForm(schedule);
                              case 'publish':
                                _publish(schedule);
                              case 'withdraw':
                                _withdraw(schedule);
                              case 'delete':
                                _deleteDraft(schedule);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(tx('Edit')),
                            ),
                            if (schedule.status != ScheduleStatus.published)
                              PopupMenuItem(
                                value: 'publish',
                                child: Text(tx('Publish')),
                              ),
                            if (schedule.status == ScheduleStatus.published)
                              PopupMenuItem(
                                value: 'withdraw',
                                child: Text(tx('Withdraw')),
                              ),
                            if (schedule.status == ScheduleStatus.draft)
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
