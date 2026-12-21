import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../admin/data/models/official_account_model.dart';
import '../../../admin/presentation/widgets/admin_dialogs.dart';
import '../../../admin/presentation/widgets/admin_feedback_state.dart';
import '../../data/models/tanker_models.dart';
import '../../data/repositories/tanker_repository.dart';
import 'operator_form_screen.dart';

/// Tanker services for the State Administrator (all districts) and for
/// district, municipal and taluka administrators (their district):
/// water requests, government and private operators, and tanker vehicles.
class TankerManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const TankerManagementScreen({super.key, required this.account});

  @override
  State<TankerManagementScreen> createState() => _TankerManagementScreenState();
}

class _TankerManagementScreenState extends State<TankerManagementScreen> {
  final _repository = TankerRepository();
  final _dateFormat = DateFormat('d MMM, h:mm a');

  late final String? _ownDistrict = widget.account.workingDistrict;
  String? _districtFilter;

  late Stream<List<WaterRequest>> _requests;
  late Stream<List<TankerOperator>> _operators;
  late Stream<List<Tanker>> _tankers;

  bool _openRequestsOnly = true;

  String? get _district => _ownDistrict ?? _districtFilter;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    _requests = _repository.watchRequests(_district);
    _operators = _repository.watchOperators(_district);
    _tankers = _repository.watchTankers(_district);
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

  // ------------------------------------------------------------------
  // Requests
  // ------------------------------------------------------------------

  Future<void> _assign(WaterRequest request, List<Tanker> tankers) async {
    final eligible = tankers
        .where((t) => t.isActive && t.scopeId == request.scopeId)
        .toList();
    if (eligible.isEmpty) {
      AdminDialogs.showMessage(
        context,
        'No active tankers are registered in ${request.scopeId}. Register a '
        'tanker for a verified operator first.',
      );
      return;
    }

    final selected = await showDialog<Tanker>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Assign ${request.reference}'),
        children: [
          for (final tanker in eligible)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(tanker),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(tanker.registrationNumber),
                subtitle: Text(
                  '${tanker.operatorName} (${tanker.operatorType.label}) · '
                  '${tanker.capacityLitres} L',
                ),
              ),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    await _run(
      () => _repository.assignRequest(request, selected),
      'Tanker ${selected.registrationNumber} assigned.',
    );
  }

  Future<void> _deliver(WaterRequest request) async {
    final note = await AdminDialogs.askText(
      context,
      title: 'Confirm delivery',
      label: 'Delivery note (optional), e.g. litres delivered',
      action: 'Mark delivered',
      optional: true,
    );
    if (note == null || !mounted) return;
    await _run(
      () => _repository.markDelivered(request, note),
      'Delivery recorded.',
    );
  }

  Future<void> _reject(WaterRequest request) async {
    final reason = await AdminDialogs.askText(
      context,
      title: 'Reject request',
      label: 'Reason shown to the citizen',
      action: 'Reject',
    );
    if (reason == null || !mounted) return;
    await _run(
      () => _repository.rejectRequest(request, reason),
      'Request rejected.',
    );
  }

  Widget _requestsTab() {
    return StreamBuilder<List<Tanker>>(
      stream: _tankers,
      builder: (context, tankerSnapshot) {
        final tankers = tankerSnapshot.data ?? const <Tanker>[];
        return StreamBuilder<List<WaterRequest>>(
          stream: _requests,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _error('water requests');
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final requests = snapshot.data!
                .where((r) => !_openRequestsOnly || r.status.isOpen)
                .toList();

            return Column(
              children: [
                SwitchListTile(
                  title: const Text('Show open requests only'),
                  value: _openRequestsOnly,
                  onChanged: (v) => setState(() => _openRequestsOnly = v),
                ),
                Expanded(
                  child: requests.isEmpty
                      ? const AdminFeedbackState(
                          icon: Icons.water_drop_outlined,
                          title: 'No water requests',
                          message:
                              'Tanker requests submitted by citizens in this '
                              'area will appear here.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: requests.length,
                          itemBuilder: (context, index) =>
                              _requestCard(requests[index], tankers),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _requestCard(WaterRequest request, List<Tanker> tankers) {
    final status = request.status;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${request.reference} · ${request.quantityLitres} L',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                _statusChip(status.label, _requestColor(status)),
              ],
            ),
            const SizedBox(height: 6),
            Text('${request.locationText}, ${request.scopeId}'),
            Text(
              '${request.purpose.label} · ${request.requesterName} · '
              '${request.contactPhone}',
            ),
            if (request.createdAt != null)
              Text(
                'Requested ${_dateFormat.format(request.createdAt!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (request.notes != null && request.notes!.isNotEmpty)
              Text('Note: ${request.notes}'),
            if (request.assignedTankerId != null)
              Text(
                'Tanker ${request.assignedTankerId} · '
                '${request.assignedOperatorName ?? ''}',
              ),
            if (request.statusReason != null)
              Text('Reason: ${request.statusReason}'),
            if (request.deliveryNote != null)
              Text('Delivery: ${request.deliveryNote}'),
            if (status.isOpen) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (status == RequestStatus.submitted ||
                      status == RequestStatus.assigned)
                    FilledButton.tonal(
                      onPressed: () => _assign(request, tankers),
                      child: Text(
                        status == RequestStatus.submitted
                            ? 'Assign tanker'
                            : 'Reassign',
                      ),
                    ),
                  if (status == RequestStatus.assigned)
                    OutlinedButton(
                      onPressed: () => _run(
                        () => _repository.markInTransit(request),
                        'Marked as on the way.',
                      ),
                      child: const Text('Dispatched'),
                    ),
                  if (status == RequestStatus.assigned ||
                      status == RequestStatus.inTransit)
                    OutlinedButton(
                      onPressed: () => _deliver(request),
                      child: const Text('Delivered'),
                    ),
                  if (status == RequestStatus.submitted ||
                      status == RequestStatus.assigned)
                    TextButton(
                      onPressed: () => _reject(request),
                      child: const Text('Reject'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _requestColor(RequestStatus status) => switch (status) {
    RequestStatus.submitted => Colors.orange,
    RequestStatus.assigned || RequestStatus.inTransit => Colors.blue,
    RequestStatus.delivered => Colors.green,
    RequestStatus.rejected || RequestStatus.cancelled => Colors.grey,
  };

  // ------------------------------------------------------------------
  // Operators
  // ------------------------------------------------------------------

  Future<void> _openOperatorForm([TankerOperator? existing]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OperatorFormScreen(
          account: widget.account,
          existing: existing,
          repository: _repository,
        ),
      ),
    );
  }

  Future<void> _changeOperatorStatus(
    TankerOperator operator,
    OperatorStatus status,
  ) async {
    String? reason;
    if (status == OperatorStatus.verified) {
      final ok = await AdminDialogs.confirm(
        context,
        title: 'Verify ${operator.name}?',
        message:
            'Confirm you have checked the operator\'s licence, vehicle and '
            'water source documents. Verified operators are listed publicly '
            'and can be assigned requests.',
        action: 'Verify',
      );
      if (!ok) return;
    } else {
      reason = await AdminDialogs.askText(
        context,
        title: '${status.label}: ${operator.name}',
        label: 'Reason',
        action: status.label,
      );
      if (reason == null) return;
    }
    if (!mounted) return;
    await _run(
      () => _repository.setOperatorStatus(operator, status, reason: reason),
      'Operator ${status.label.toLowerCase()}.',
    );
  }

  Widget _operatorsTab() {
    return StreamBuilder<List<TankerOperator>>(
      stream: _operators,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error('operators');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final operators = snapshot.data!;
        if (operators.isEmpty) {
          return const AdminFeedbackState(
            icon: Icons.business_outlined,
            title: 'No tanker operators',
            message:
                'Add authorised government operators, or private operators '
                'for verification, with the button below.',
          );
        }
        final pending = operators
            .where((o) => o.status == OperatorStatus.pending)
            .toList();
        final others = operators
            .where((o) => o.status != OperatorStatus.pending)
            .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          children: [
            if (pending.isNotEmpty) ...[
              Text(
                'Awaiting verification (${pending.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...pending.map(_operatorCard),
              const SizedBox(height: 16),
            ],
            Text('Operators', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...others.map(_operatorCard),
          ],
        );
      },
    );
  }

  Widget _operatorCard(TankerOperator operator) {
    final status = operator.status;
    final color = switch (status) {
      OperatorStatus.verified => Colors.green,
      OperatorStatus.pending => Colors.orange,
      _ => Colors.red,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          operator.type == OperatorType.government
              ? Icons.account_balance
              : Icons.storefront,
        ),
        title: Text(operator.name),
        subtitle: Text(
          [
            '${operator.type.label} · ${operator.scopeId} · ${operator.contactPhone}',
            if (operator.serviceAreas.isNotEmpty)
              'Areas: ${operator.serviceAreas.join(', ')}',
            if (operator.applicantUid != null) 'Applied through the app',
            if (operator.statusReason != null &&
                status != OperatorStatus.verified)
              'Reason: ${operator.statusReason}',
          ].join('\n'),
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          icon: _statusChip(status.label, color),
          onSelected: (value) {
            switch (value) {
              case 'edit':
                _openOperatorForm(operator);
              case 'verify':
                _changeOperatorStatus(operator, OperatorStatus.verified);
              case 'reject':
                _changeOperatorStatus(operator, OperatorStatus.rejected);
              case 'suspend':
                _changeOperatorStatus(operator, OperatorStatus.suspended);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit details')),
            if (status != OperatorStatus.verified)
              const PopupMenuItem(value: 'verify', child: Text('Verify')),
            if (status == OperatorStatus.pending)
              const PopupMenuItem(value: 'reject', child: Text('Reject')),
            if (status == OperatorStatus.verified)
              const PopupMenuItem(value: 'suspend', child: Text('Suspend')),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Tankers
  // ------------------------------------------------------------------

  Future<void> _registerTanker(List<TankerOperator> operators) async {
    final verified = operators.where((o) => o.isVerified).toList();
    if (verified.isEmpty) {
      AdminDialogs.showMessage(
        context,
        'Add or verify an operator first. Tankers can only belong to '
        'verified operators.',
      );
      return;
    }
    final result = await showDialog<(String, int, TankerOperator)>(
      context: context,
      builder: (_) => _TankerDialog(operators: verified),
    );
    if (result == null || !mounted) return;
    final (registration, capacity, operator) = result;
    await _run(
      () => _repository.registerTanker(
        registrationNumber: registration,
        capacityLitres: capacity,
        operator: operator,
      ),
      'Tanker $registration registered.',
    );
  }

  Widget _tankersTab() {
    return StreamBuilder<List<Tanker>>(
      stream: _tankers,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error('tankers');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tankers = snapshot.data!;
        if (tankers.isEmpty) {
          return const AdminFeedbackState(
            icon: Icons.local_shipping_outlined,
            title: 'No tankers registered',
            message:
                'Register tanker vehicles for verified operators with the '
                'button below.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          itemCount: tankers.length,
          itemBuilder: (context, index) {
            final tanker = tankers[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: SwitchListTile(
                secondary: const Icon(Icons.local_shipping_outlined),
                title: Text(tanker.registrationNumber),
                subtitle: Text(
                  '${tanker.capacityLitres} L · ${tanker.operatorName} '
                  '(${tanker.operatorType.label}) · ${tanker.scopeId}',
                ),
                value: tanker.isActive,
                onChanged: (active) => _run(
                  () => _repository.setTankerActive(tanker, active),
                  active ? 'Tanker activated.' : 'Tanker taken off duty.',
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ------------------------------------------------------------------
  // Layout
  // ------------------------------------------------------------------

  Widget _statusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12)),
    );
  }

  Widget _error(String what) => AdminFeedbackState(
    icon: Icons.lock_outline,
    title: 'Unable to load $what',
    message: 'Check your connection, and that your account is active.',
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Builder(
        builder: (context) {
          final tabs = DefaultTabController.of(context);
          return Scaffold(
            appBar: AppBar(
              title: const Text('Tanker Management'),
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Requests'),
                  Tab(text: 'Operators'),
                  Tab(text: 'Tankers'),
                ],
              ),
            ),
            floatingActionButton: AnimatedBuilder(
              animation: tabs,
              builder: (context, _) {
                if (tabs.index == 1) {
                  return FloatingActionButton.extended(
                    onPressed: () => _openOperatorForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add operator'),
                  );
                }
                if (tabs.index == 2) {
                  return StreamBuilder<List<TankerOperator>>(
                    stream: _operators,
                    builder: (context, snapshot) =>
                        FloatingActionButton.extended(
                          onPressed: () =>
                              _registerTanker(snapshot.data ?? const []),
                          icon: const Icon(Icons.add),
                          label: const Text('Register tanker'),
                        ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            body: Column(
              children: [
                if (_ownDistrict == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: DropdownButtonFormField<String?>(
                      initialValue: _districtFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'District',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All districts'),
                        ),
                        ...DistrictScope.districts.map(
                          (d) => DropdownMenuItem<String?>(
                            value: d,
                            child: Text(d),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _districtFilter = value;
                        _subscribe();
                      }),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text('District: $_ownDistrict'),
                  ),
                Expanded(
                  child: TabBarView(
                    children: [_requestsTab(), _operatorsTab(), _tankersTab()],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TankerDialog extends StatefulWidget {
  final List<TankerOperator> operators;

  const _TankerDialog({required this.operators});

  @override
  State<_TankerDialog> createState() => _TankerDialogState();
}

class _TankerDialogState extends State<_TankerDialog> {
  final _registration = TextEditingController();
  final _capacity = TextEditingController(text: '10000');
  TankerOperator? _operator;
  String? _error;

  @override
  void dispose() {
    _registration.dispose();
    _capacity.dispose();
    super.dispose();
  }

  void _submit() {
    final registration = normaliseRegistrationNumber(_registration.text);
    final capacity = int.tryParse(_capacity.text.trim());
    if (registration == null) {
      setState(() => _error = 'Enter a registration number like MH12AB1234.');
      return;
    }
    if (capacity == null || capacity < 1000 || capacity > 50000) {
      setState(() => _error = 'Capacity must be 1,000 to 50,000 litres.');
      return;
    }
    if (_operator == null) {
      setState(() => _error = 'Choose the operator.');
      return;
    }
    Navigator.of(context).pop((registration, capacity, _operator!));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Register tanker'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _registration,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Vehicle registration number',
                hintText: 'MH12AB1234',
              ),
            ),
            TextField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Capacity (litres)'),
            ),
            DropdownButtonFormField<TankerOperator>(
              initialValue: _operator,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Verified operator'),
              items: widget.operators
                  .map(
                    (o) => DropdownMenuItem(
                      value: o,
                      child: Text('${o.name} (${o.scopeId})'),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _operator = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Register')),
      ],
    );
  }
}
