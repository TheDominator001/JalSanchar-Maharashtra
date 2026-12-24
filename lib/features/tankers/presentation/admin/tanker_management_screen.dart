import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../admin/data/models/official_account_model.dart';
import '../../../admin/presentation/widgets/admin_dialogs.dart';
import '../../../admin/presentation/widgets/admin_feedback_state.dart';
import '../../data/models/tanker_models.dart';
import '../../data/repositories/tanker_repository.dart';
import 'operator_form_screen.dart';

/// Approved tanker sellers. District, municipal and taluka administrators
/// add government operators and approve private operators in their area,
/// and register their tanker vehicles. Citizens then contact approved
/// sellers directly. The State Administrator can view everything here but
/// cannot approve or edit.
class TankerManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const TankerManagementScreen({super.key, required this.account});

  @override
  State<TankerManagementScreen> createState() => _TankerManagementScreenState();
}

class _TankerManagementScreenState extends State<TankerManagementScreen> {
  final _repository = TankerRepository();

  late final String? _ownDistrict = widget.account.workingDistrict;
  String? _districtFilter;

  late Stream<List<TankerOperator>> _operators;
  late Stream<List<Tanker>> _tankers;

  /// Only local administrators approve and edit; others view.
  late final bool _canEdit = _ownDistrict != null;

  String? get _district => _ownDistrict ?? _districtFilter;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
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
        message: tx(
          'Confirm you have checked the operator\'s licence, vehicle and '
          'water source documents. Approved operators are listed for '
          'citizens with their contact number.',
        ),
        action: 'Verify',
      );
      if (!ok) return;
    } else {
      reason = await AdminDialogs.askText(
        context,
        title: '${status.label}: ${operator.name}',
        label: tx('Reason'),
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
          return AdminFeedbackState(
            icon: Icons.business_outlined,
            title: tx('No tanker operators'),
            message: tx(
              'Local administrators add government operators and approve '
              'private sellers here.',
            ),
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
            Text(
              tx('Operators'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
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
        trailing: !_canEdit
            ? _statusChip(status.label, color)
            : PopupMenuButton<String>(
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
                  PopupMenuItem(value: 'edit', child: Text(tx('Edit details'))),
                  if (status != OperatorStatus.verified)
                    PopupMenuItem(value: 'verify', child: Text(tx('Verify'))),
                  if (status == OperatorStatus.pending)
                    PopupMenuItem(value: 'reject', child: Text(tx('Reject'))),
                  if (status == OperatorStatus.verified)
                    PopupMenuItem(value: 'suspend', child: Text(tx('Suspend'))),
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
          return AdminFeedbackState(
            icon: Icons.local_shipping_outlined,
            title: tx('No tankers registered'),
            message: tx('Tanker vehicles of approved operators appear here.'),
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
                onChanged: !_canEdit
                    ? null
                    : (active) => _run(
                        () => _repository.setTankerActive(tanker, active),
                        active
                            ? tx('Tanker activated.')
                            : 'Tanker taken off duty.',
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
        color: AppTheme.fill(color.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(color: AppTheme.ink(color), fontSize: 15),
      ),
    );
  }

  Widget _error(String what) => AdminFeedbackState(
    icon: Icons.lock_outline,
    title: 'Unable to load $what',
    message: tx('Check your connection, and that your account is active.'),
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) {
          final tabs = DefaultTabController.of(context);
          return Scaffold(
            appBar: AppBar(
              title: Text(tx('Tanker Sellers')),
              bottom: TabBar(
                tabs: [
                  Tab(text: tx('Operators')),
                  Tab(text: tx('Tankers')),
                ],
              ),
            ),
            floatingActionButton: AnimatedBuilder(
              animation: tabs,
              builder: (context, _) {
                if (!_canEdit) return const SizedBox.shrink();
                if (tabs.index == 0) {
                  return FloatingActionButton.extended(
                    onPressed: () => _openOperatorForm(),
                    icon: const Icon(Icons.add),
                    label: Text(tx('Add operator')),
                  );
                }
                if (tabs.index == 1) {
                  return StreamBuilder<List<TankerOperator>>(
                    stream: _operators,
                    builder: (context, snapshot) =>
                        FloatingActionButton.extended(
                          onPressed: () =>
                              _registerTanker(snapshot.data ?? const []),
                          icon: const Icon(Icons.add),
                          label: Text(tx('Register tanker')),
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
                      decoration: InputDecoration(
                        labelText: tx('District'),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(tx('All districts')),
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
                if (!_canEdit)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      tx(
                        'View only. Local administrators approve sellers in '
                        'their district.',
                      ),
                    ),
                  ),
                Expanded(
                  child: TabBarView(children: [_operatorsTab(), _tankersTab()]),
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
      title: Text(tx('Register tanker')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _registration,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: tx('Vehicle registration number'),
                hintText: tx('MH12AB1234'),
              ),
            ),
            TextField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tx('Capacity (litres)')),
            ),
            DropdownButtonFormField<TankerOperator>(
              initialValue: _operator,
              isExpanded: true,
              decoration: InputDecoration(labelText: tx('Verified operator')),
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
          child: Text(tx('Cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(tx('Register'))),
      ],
    );
  }
}
