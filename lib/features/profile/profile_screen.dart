import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/scope/district_scope.dart';
import '../../shared/services/selected_area_storage.dart';
import '../citizen/presentation/citizen_sign_in.dart';
import 'citizen_profile_repository.dart';

/// Citizen profile and address management (module 29): name, verified
/// mobile number and home address (District, Taluka, Village or urban
/// body and ward, and Colony or locality).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: CitizenAuthGate(
        purpose: 'manage your profile',
        builder: (context, user) => _ProfileForm(user: user),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  final User user;

  const _ProfileForm({required this.user});

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _repository = CitizenProfileRepository();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _taluka = TextEditingController();
  final _village = TextEditingController();
  final _urbanBody = TextEditingController();
  final _ward = TextEditingController();
  final _colony = TextEditingController();
  String? _district;
  String _areaType = 'rural';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _repository.load(widget.user.uid);
    final saved = await SelectedAreaStorage.getSavedArea();
    if (!mounted) return;
    setState(() {
      _name.text = profile?.displayName ?? widget.user.displayName ?? '';
      _areaType =
          profile?.areaType ?? (saved['type'] == 'Urban' ? 'urban' : 'rural');
      _district =
          profile?.district ?? DistrictScope.fromName(saved['districtName']);
      _taluka.text = profile?.taluka ?? saved['talukaName'] ?? '';
      _village.text = profile?.village ?? saved['villageName'] ?? '';
      _urbanBody.text =
          profile?.urbanBody ??
          saved['urbanBodyName']?.split(' - ').first ??
          '';
      _ward.text = profile?.ward ?? saved['wardName'] ?? '';
      _colony.text = profile?.colony ?? '';
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _taluka, _village, _urbanBody, _ward, _colony]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _value(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final rural = _areaType == 'rural';
    try {
      await _repository.save(
        widget.user.uid,
        CitizenProfile(
          displayName: _name.text.trim(),
          phoneNumber: widget.user.phoneNumber,
          areaType: _areaType,
          district: _district,
          taluka: rural ? _value(_taluka) : null,
          village: rural ? _value(_village) : null,
          urbanBody: rural ? null : _value(_urbanBody),
          ward: rural ? null : _value(_ward),
          colony: _value(_colony),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile saved.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your profile.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final rural = _areaType == 'rural';

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Full name',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().length < 2) ? 'Enter your name.' : null,
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Mobile number (verified at sign-in)',
              border: OutlineInputBorder(),
            ),
            child: Text(widget.user.phoneNumber ?? 'Not linked'),
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'rural', label: Text('Rural')),
              ButtonSegment(value: 'urban', label: Text('Urban')),
            ],
            selected: {_areaType},
            onSelectionChanged: (v) => setState(() => _areaType = v.first),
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
          ),
          const SizedBox(height: 12),
          if (rural) ...[
            _field(_taluka, 'Taluka'),
            _field(_village, 'Village'),
          ] else ...[
            _field(
              _urbanBody,
              'Municipal Corporation, Council or Nagar Panchayat',
            ),
            _field(_ward, 'Ward'),
          ],
          _field(_colony, 'Colony or locality'),
          const Text(
            'Tip: use My Area to pick your district, taluka, village or ward '
            'from the official lists; they are filled in here automatically.',
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save profile'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLength: 160,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          counterText: '',
        ),
      ),
    );
  }
}
