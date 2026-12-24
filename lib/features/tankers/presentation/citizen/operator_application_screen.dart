import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../citizen/presentation/citizen_sign_in.dart';
import '../../data/models/tanker_models.dart';

/// A private tanker operator applies for verification (module 21). The
/// application is pending until a district or State official verifies it.
class OperatorApplicationScreen extends StatelessWidget {
  const OperatorApplicationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('Private operator registration'))),
      body: CitizenAuthGate(
        purpose: 'register as a tanker operator',
        builder: (context, user) => _ApplicationBody(user: user),
      ),
    );
  }
}

class _ApplicationBody extends StatefulWidget {
  final User user;

  const _ApplicationBody({required this.user});

  @override
  State<_ApplicationBody> createState() => _ApplicationBodyState();
}

class _ApplicationBodyState extends State<_ApplicationBody> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _business = TextEditingController();
  late final _phone = TextEditingController(
    text: widget.user.phoneNumber?.replaceFirst('+91', '') ?? '',
  );
  final _areas = TextEditingController();
  final _licence = TextEditingController();
  final _vehicles = TextEditingController();
  final _source = TextEditingController();
  String? _district;
  bool _saving = false;

  late final _ref = FirebaseFirestore.instance
      .collection('tanker_operators')
      .doc(widget.user.uid);

  @override
  void dispose() {
    for (final c in [
      _name,
      _business,
      _phone,
      _areas,
      _licence,
      _vehicles,
      _source,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final uid = widget.user.uid;
    try {
      await _ref.set({
        'name': _name.text.trim(),
        'operatorType': 'private',
        'organisation': _business.text.trim().isEmpty
            ? null
            : _business.text.trim(),
        'contactPhone': normaliseIndianMobile(_phone.text),
        'scopeId': _district,
        'serviceAreas': _areas.text
            .split(',')
            .map((a) => a.trim())
            .where((a) => a.isNotEmpty)
            .toSet()
            .toList(),
        'verificationStatus': 'pending',
        'verifiedBy': null,
        'verifiedAt': null,
        'statusReason': null,
        'applicantUid': uid,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance
          .collection('operator_verifications')
          .doc(uid)
          .set({
            'documents': [
              {
                'label': 'Transport or trade licence',
                'reference': _licence.text.trim(),
              },
              {
                'label': 'Tanker registration numbers',
                'reference': _vehicles.text.trim(),
              },
              {
                'label': 'Water source and quality certificate',
                'reference': _source.text.trim(),
              },
            ],
            'updatedBy': uid,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tx(
              'Application submitted. You will be notified after verification.',
            ),
          ),
          backgroundColor: AppTheme.fill(Colors.green),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tx('Could not submit. Check the details and try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _ref.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.exists) {
          final o = TankerOperator.fromJson(_ref.id, snapshot.data!.data()!);
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('Status: ${o.status.label}'),
                if (o.statusReason != null) Text('Reason: ${o.statusReason}'),
                const SizedBox(height: 8),
                Text(
                  o.isVerified
                      ? 'You are approved and listed for citizens in ${o.scopeId}, with your contact number.'
                      : 'Your local administration in ${o.scopeId} will check your documents before you are listed.',
                ),
              ],
            ),
          );
        }
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                tx(
                  'Once your local administration approves you, citizens in '
                  'your district will see your name and contact number and can '
                  'call you directly.',
                ),
              ),
              const SizedBox(height: 16),
              _field(_name, tx('Your name or operator name'), min: 3),
              _field(_business, tx('Business name (optional)'), min: 0),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: tx('Contact mobile number'),
                  prefixText: '+91 ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => normaliseIndianMobile(v ?? '') == null
                    ? tx('Enter a valid mobile number.')
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _district,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tx('District'),
                  border: OutlineInputBorder(),
                ),
                items: DistrictScope.districts
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => setState(() => _district = v),
                validator: (v) => v == null ? tx('Choose a district.') : null,
              ),
              const SizedBox(height: 12),
              _field(_areas, tx('Service areas (comma separated)'), min: 0),
              _field(_licence, tx('Transport or trade licence number'), min: 3),
              _field(_vehicles, tx('Tanker registration numbers'), min: 4),
              _field(
                _source,
                tx('Water source and quality certificate number'),
                min: 3,
              ),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(tx('Submit for verification')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _field(TextEditingController c, String label, {required int min}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) =>
            (v?.trim().length ?? 0) < min ? tx('Required.') : null,
      ),
    );
  }
}
