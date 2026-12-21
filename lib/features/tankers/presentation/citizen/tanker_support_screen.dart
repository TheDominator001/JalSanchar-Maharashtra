import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../citizen/presentation/citizen_sign_in.dart';
import '../../../notifications/presentation/notifications_screen.dart';
import '../../data/models/tanker_models.dart';
import '../../data/repositories/tanker_repository.dart';
import 'operator_application_screen.dart';

/// Citizen tanker support: verified operators in the saved district, a
/// tanker water request form, and the citizen's own requests.
class TankerSupportScreen extends StatefulWidget {
  const TankerSupportScreen({super.key});

  @override
  State<TankerSupportScreen> createState() => _TankerSupportScreenState();
}

class _TankerSupportScreenState extends State<TankerSupportScreen> {
  final _repository = TankerRepository();
  CitizenArea? _area;

  @override
  void initState() {
    super.initState();
    CitizenArea.load().then((area) {
      if (mounted) setState(() => _area = area);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tanker Support'),
          actions: [
            IconButton(
              tooltip: 'Notifications',
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Request'),
              Tab(text: 'My requests'),
              Tab(text: 'Operators'),
            ],
          ),
        ),
        body: _area == null
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  CitizenAuthGate(
                    purpose: 'request tanker water',
                    builder: (context, user) => _RequestForm(
                      user: user,
                      area: _area!,
                      repository: _repository,
                      onSubmitted: () =>
                          DefaultTabController.of(context).animateTo(1),
                    ),
                  ),
                  CitizenAuthGate(
                    purpose: 'see your requests',
                    builder: (context, user) =>
                        _MyRequests(user: user, repository: _repository),
                  ),
                  _OperatorDirectory(
                    district: _area!.district,
                    repository: _repository,
                  ),
                ],
              ),
      ),
    );
  }
}

class _RequestForm extends StatefulWidget {
  final User user;
  final CitizenArea area;
  final TankerRepository repository;
  final VoidCallback onSubmitted;

  const _RequestForm({
    required this.user,
    required this.area,
    required this.repository,
    required this.onSubmitted,
  });

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _phone = TextEditingController(
    text: widget.user.phoneNumber?.replaceFirst('+91', '') ?? '',
  );
  late final _location = TextEditingController(text: widget.area.locationText);
  final _quantity = TextEditingController(text: '5000');
  final _notes = TextEditingController();
  late String? _district = widget.area.district;
  late String _areaType = widget.area.areaType;
  RequestPurpose _purpose = RequestPurpose.drinking;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await widget.repository.submitRequest(
        uid: widget.user.uid,
        requesterName: _name.text.trim(),
        contactPhone: normaliseIndianMobile(_phone.text)!,
        scopeId: _district!,
        areaType: _areaType,
        locationText: _location.text.trim(),
        quantityLitres: int.parse(_quantity.text.trim()),
        purpose: _purpose,
        notes: _notes.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request WR-${id.substring(0, 8).toUpperCase()} submitted. '
            'You will be notified when a tanker is assigned.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      _notes.clear();
      widget.onSubmitted();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not submit the request. Check the details.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Your name',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().length < 2) ? 'Enter your name.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Contact mobile number',
              prefixText: '+91 ',
              border: OutlineInputBorder(),
            ),
            validator: (v) => normaliseIndianMobile(v ?? '') == null
                ? 'Enter a valid mobile number.'
                : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _district,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'District',
              border: OutlineInputBorder(),
            ),
            items: DistrictScope.districts
                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                .toList(),
            onChanged: (v) => setState(() => _district = v),
            validator: (v) => v == null ? 'Choose your district.' : null,
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'rural', label: Text('Rural')),
              ButtonSegment(value: 'urban', label: Text('Urban')),
            ],
            selected: {_areaType},
            onSelectionChanged: (v) => setState(() => _areaType = v.first),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _location,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Delivery location',
              helperText:
                  'Village, habitation or ward and locality, with a landmark',
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Enter the delivery location.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _quantity,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quantity needed (litres)',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final q = int.tryParse(v?.trim() ?? '');
              return (q == null || q < 500 || q > 50000)
                  ? 'Enter 500 to 50,000 litres.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<RequestPurpose>(
            initialValue: _purpose,
            decoration: const InputDecoration(
              labelText: 'Purpose',
              border: OutlineInputBorder(),
            ),
            items: RequestPurpose.values
                .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                .toList(),
            onChanged: (v) => setState(() => _purpose = v ?? _purpose),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _notes,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Notes for the office (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit request'),
          ),
        ],
      ),
    );
  }
}

class _MyRequests extends StatelessWidget {
  final User user;
  final TankerRepository repository;

  const _MyRequests({required this.user, required this.repository});

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('d MMM, h:mm a');
    return StreamBuilder<List<WaterRequest>>(
      stream: repository.watchMyRequests(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load your requests.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = snapshot.data!;
        if (requests.isEmpty) {
          return const Center(child: Text('You have no tanker requests yet.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final r = requests[index];
            final canCancel =
                r.status == RequestStatus.submitted ||
                r.status == RequestStatus.assigned;
            return Card(
              child: ListTile(
                title: Text('${r.reference} · ${r.status.label}'),
                subtitle: Text(
                  [
                    '${r.quantityLitres} L · ${r.locationText}',
                    if (r.createdAt != null)
                      'Requested ${format.format(r.createdAt!)}',
                    if (r.assignedTankerId != null)
                      'Tanker ${r.assignedTankerId} · ${r.assignedOperatorName ?? ''}',
                    if (r.statusReason != null) 'Reason: ${r.statusReason}',
                    if (r.deliveredAt != null)
                      'Delivered ${format.format(r.deliveredAt!)}',
                  ].join('\n'),
                ),
                isThreeLine: true,
                trailing: canCancel
                    ? TextButton(
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Cancel this request?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: const Text('No'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  child: const Text('Cancel request'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await repository.cancelRequest(r.id, user.uid);
                          }
                        },
                        child: const Text('Cancel'),
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }
}

class _OperatorDirectory extends StatelessWidget {
  final String? district;
  final TankerRepository repository;

  const _OperatorDirectory({required this.district, required this.repository});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TankerOperator>>(
      stream: repository.watchVerifiedOperators(district),
      builder: (context, snapshot) {
        final operators = snapshot.data ?? const <TankerOperator>[];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              district == null
                  ? 'Verified tanker operators in Maharashtra'
                  : 'Verified tanker operators in $district',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Only government-authorised and verified private operators '
              'are listed.',
            ),
            const SizedBox(height: 12),
            if (snapshot.hasError)
              const Text('Unable to load operators.')
            else if (!snapshot.hasData)
              const Center(child: CircularProgressIndicator())
            else if (operators.isEmpty)
              const Text('No verified operators are listed for this area yet.')
            else
              for (final o in operators)
                Card(
                  child: ListTile(
                    leading: Icon(
                      o.type == OperatorType.government
                          ? Icons.account_balance
                          : Icons.storefront,
                    ),
                    title: Text(o.name),
                    subtitle: Text(
                      '${o.type.label} · ${o.contactPhone}'
                      '${o.serviceAreas.isEmpty ? '' : '\nAreas: ${o.serviceAreas.join(', ')}'}',
                    ),
                  ),
                ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              icon: const Icon(Icons.app_registration),
              label: const Text('Register as a private tanker operator'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OperatorApplicationScreen(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
