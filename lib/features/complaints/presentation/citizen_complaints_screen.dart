import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/scope/district_scope.dart';
import '../../citizen/presentation/citizen_sign_in.dart';
import '../../tankers/data/models/tanker_models.dart';
import '../data/complaint_repository.dart';

/// Citizens file water-related complaints, get a reference number and
/// follow official responses (module 18).
class CitizenComplaintsScreen extends StatelessWidget {
  const CitizenComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Complaints'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'New complaint'),
              Tab(text: 'My complaints'),
            ],
          ),
        ),
        body: CitizenAuthGate(
          purpose: 'file and track complaints',
          builder: (context, user) => TabBarView(
            children: [
              _ComplaintForm(user: user),
              _MyComplaints(user: user),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComplaintForm extends StatefulWidget {
  final User user;

  const _ComplaintForm({required this.user});

  @override
  State<_ComplaintForm> createState() => _ComplaintFormState();
}

class _ComplaintFormState extends State<_ComplaintForm> {
  final _repository = ComplaintRepository();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _phone = TextEditingController(
    text: widget.user.phoneNumber?.replaceFirst('+91', '') ?? '',
  );
  final _location = TextEditingController();
  final _description = TextEditingController();
  String? _district;
  ComplaintCategory _category = ComplaintCategory.noSupply;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    CitizenArea.load().then((area) {
      if (!mounted) return;
      setState(() {
        _district ??= area.district;
        if (_location.text.isEmpty) _location.text = area.locationText;
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final reference = await _repository.submit(
        uid: widget.user.uid,
        complainantName: _name.text.trim(),
        contactPhone: _phone.text.trim().isEmpty
            ? null
            : normaliseIndianMobile(_phone.text),
        scopeId: _district!,
        locationText: _location.text.trim(),
        category: _category,
        description: _description.text.trim(),
      );
      if (!mounted) return;
      _description.clear();
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Complaint registered'),
          content: Text(
            'Your reference number is $reference. You will be notified when '
            'officials respond.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) DefaultTabController.of(context).animateTo(1);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not submit the complaint.')),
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
              labelText: 'Mobile number (optional)',
              prefixText: '+91 ',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v != null &&
                    v.trim().isNotEmpty &&
                    normaliseIndianMobile(v) == null)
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
          TextFormField(
            controller: _location,
            decoration: const InputDecoration(
              labelText: 'Location (village, ward or locality)',
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Enter the location.'
                : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ComplaintCategory>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Type of problem',
              border: OutlineInputBorder(),
            ),
            items: ComplaintCategory.values
                .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                .toList(),
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Describe the problem',
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().length < 10)
                ? 'Write at least 10 characters.'
                : null,
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: const Text('Submit complaint'),
          ),
        ],
      ),
    );
  }
}

class _MyComplaints extends StatelessWidget {
  final User user;

  const _MyComplaints({required this.user});

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('d MMM yyyy');
    return StreamBuilder<List<Complaint>>(
      stream: ComplaintRepository().watchMine(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load your complaints.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final complaints = snapshot.data!;
        if (complaints.isEmpty) {
          return const Center(
            child: Text('You have not filed any complaints.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: complaints.length,
          itemBuilder: (context, index) {
            final c = complaints[index];
            return Card(
              child: ListTile(
                title: Text('${c.referenceNumber} · ${c.status.label}'),
                subtitle: Text(
                  [
                    '${c.category.label} · ${c.locationText}',
                    if (c.createdAt != null)
                      'Filed ${format.format(c.createdAt!)}',
                    if (c.officialResponse != null)
                      'Response: ${c.officialResponse}',
                  ].join('\n'),
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }
}
