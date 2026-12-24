import 'package:flutter/material.dart';

import '../../../../core/l10n/strings.dart';

import '../../data/models/official_account_model.dart';
import '../../data/models/managed_dam_model.dart';
import '../../data/repositories/managed_dam_repository.dart';

class DamFormScreen extends StatefulWidget {
  final OfficialAccountModel account;
  final ManagedDamModel? existingDam;

  const DamFormScreen({super.key, required this.account, this.existingDam});

  @override
  State<DamFormScreen> createState() => _DamFormScreenState();
}

class _DamFormScreenState extends State<DamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = ManagedDamRepository();

  late final TextEditingController _idController;
  late final TextEditingController _nameController;
  late final TextEditingController _districtController;
  late final TextEditingController _talukaController;
  late final TextEditingController _riverController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _categoryController;
  late final TextEditingController _scopeController;

  bool _saving = false;
  String? _selectedScope;

  bool get _isEditing => widget.existingDam != null;

  @override
  void initState() {
    super.initState();

    final dam = widget.existingDam;
    final scopes = widget.account.scopeIds
        .where((scope) => scope.trim().isNotEmpty && scope != '*')
        .toList();

    _selectedScope = dam?.scopeId ?? (scopes.length == 1 ? scopes.first : null);

    _idController = TextEditingController(text: dam?.damId ?? '');
    _nameController = TextEditingController(text: dam?.damName ?? '');
    _districtController = TextEditingController(text: dam?.district ?? '');
    _talukaController = TextEditingController(text: dam?.taluka ?? '');
    _riverController = TextEditingController(text: dam?.river ?? '');
    _latitudeController = TextEditingController(
      text: dam?.latitude?.toString() ?? '',
    );
    _longitudeController = TextEditingController(
      text: dam?.longitude?.toString() ?? '',
    );
    _categoryController = TextEditingController(text: dam?.category ?? '');
    _scopeController = TextEditingController(text: dam?.scopeId ?? '');
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _districtController.dispose();
    _talukaController.dispose();
    _riverController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _categoryController.dispose();
    _scopeController.dispose();
    super.dispose();
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  String? _coordinateValidator(String? value, {required bool latitude}) {
    if (value == null || value.trim().isEmpty) return null;

    final number = double.tryParse(value.trim());

    if (number == null) return 'Enter a valid number';

    if (latitude && (number < -90 || number > 90)) {
      return 'Latitude must be between -90 and 90';
    }

    if (!latitude && (number < -180 || number > 180)) {
      return 'Longitude must be between -180 and 180';
    }

    return null;
  }

  Future<void> _saveDam() async {
    if (!_formKey.currentState!.validate()) return;

    final account = widget.account;
    final scope = _isEditing
        ? widget.existingDam!.scopeId
        : (account.isPersonalAdministrator
              ? _scopeController.text.trim()
              : _selectedScope ?? '');

    if (!account.canAccessSectionScope(AdminSection.dams, scope)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('You are not authorized for this jurisdiction.')),
        ),
      );
      return;
    }

    if (_isEditing && !account.canAccessScope(widget.existingDam!.scopeId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tx('You cannot edit this dam record.'))),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final existing = widget.existingDam;

      final dam = ManagedDamModel(
        damId: _idController.text.trim(),
        damName: _nameController.text.trim(),
        district: _districtController.text.trim().isEmpty
            ? null
            : _districtController.text.trim(),
        taluka: _talukaController.text.trim().isEmpty
            ? null
            : _talukaController.text.trim(),
        river: _riverController.text.trim().isEmpty
            ? null
            : _riverController.text.trim(),
        latitude: double.tryParse(_latitudeController.text.trim()),
        longitude: double.tryParse(_longitudeController.text.trim()),
        category: _categoryController.text.trim().isEmpty
            ? null
            : _categoryController.text.trim(),
        dataSource: existing?.dataSource ?? 'Government Admin Portal',
        verificationStatus: existing?.verificationStatus ?? 'pending',
        publicationStatus: existing?.publicationStatus ?? 'draft',
        scopeId: scope,
        createdBy: existing?.createdBy ?? account.uid,
        updatedBy: account.uid,
        createdAt: existing?.createdAt,
        updatedAt: DateTime.now(),
        lastVerifiedAt: existing?.lastVerifiedAt,
      );

      if (_isEditing) {
        await _repository.updateDam(dam: dam);
      } else {
        await _repository.addDam(dam: dam);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? tx('Dam record updated successfully.')
                : 'Dam record added successfully.',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to save dam: $error')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final scopes =
        account.scopeIds
            .where((scope) => scope.trim().isNotEmpty && scope != '*')
            .toList()
          ..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tx('Edit Dam') : tx('Add New Dam')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              tx('Dam Information'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),

            _field(
              tx('Dam ID'),
              _idController,
              validator: _requiredValidator,
              enabled: !_isEditing,
            ),

            _field(
              tx('Dam Name'),
              _nameController,
              validator: _requiredValidator,
            ),

            _field(tx('District'), _districtController),

            _field(tx('Taluka'), _talukaController),

            _field(tx('River'), _riverController),

            _field(
              tx('Latitude'),
              _latitudeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              validator: (value) => _coordinateValidator(value, latitude: true),
            ),

            _field(
              tx('Longitude'),
              _longitudeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              validator: (value) =>
                  _coordinateValidator(value, latitude: false),
            ),

            _field(tx('Dam Category'), _categoryController),

            const SizedBox(height: 8),

            Text(
              tx('Jurisdiction'),
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            if (account.isPersonalAdministrator)
              _field(
                tx('Scope ID'),
                _scopeController,
                validator: _requiredValidator,
                enabled: !_isEditing,
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _selectedScope,
                decoration: InputDecoration(
                  labelText: tx('Authorized Scope'),
                  border: OutlineInputBorder(),
                ),
                items: scopes
                    .map(
                      (scope) =>
                          DropdownMenuItem(value: scope, child: Text(scope)),
                    )
                    .toList(),
                onChanged: _isEditing
                    ? null
                    : (value) {
                        setState(() => _selectedScope = value);
                      },
                validator: (value) =>
                    value == null ? tx('Select a jurisdiction') : null,
              ),

            const SizedBox(height: 20),

            if (_isEditing)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(tx('Verification status')),
                  subtitle: Text(widget.existingDam!.verificationStatus),
                ),
              ),

            if (_isEditing)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.public_outlined),
                  title: Text(tx('Publication status')),
                  subtitle: Text(widget.existingDam!.publicationStatus),
                ),
              ),

            const SizedBox(height: 24),

            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveDam,
                icon: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? tx('Saving...') : tx('Save Dam Record')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
