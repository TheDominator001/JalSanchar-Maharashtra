import 'package:flutter/material.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../admin/data/models/official_account_model.dart';
import '../../../admin/presentation/widgets/admin_dialogs.dart';
import '../../data/models/tanker_models.dart';
import '../../data/repositories/tanker_repository.dart';

/// Adds a tanker operator, or edits an existing operator's details and
/// verification document references.
class OperatorFormScreen extends StatefulWidget {
  final OfficialAccountModel account;
  final TankerOperator? existing;
  final TankerRepository repository;

  const OperatorFormScreen({
    super.key,
    required this.account,
    required this.repository,
    this.existing,
  });

  @override
  State<OperatorFormScreen> createState() => _OperatorFormScreenState();
}

class _OperatorFormScreenState extends State<OperatorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _organisation = TextEditingController(
    text: widget.existing?.organisation,
  );
  late final _phone = TextEditingController(
    text: widget.existing?.contactPhone.replaceFirst('+91', ''),
  );
  late final _areas = TextEditingController(
    text: widget.existing?.serviceAreas.join(', '),
  );

  late OperatorType _type = widget.existing?.type ?? OperatorType.government;
  late String? _district =
      widget.existing?.scopeId ?? widget.account.workingDistrict;

  final List<_DocumentRow> _documents = [];
  bool _saving = false;
  bool _loadingDocuments = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() => _loadingDocuments = true);
    try {
      final documents = await widget.repository.loadDocuments(
        widget.existing!.id,
      );
      for (final d in documents) {
        _documents.add(_DocumentRow(d['label']!, d['reference']!));
      }
    } catch (_) {
      // No documents recorded yet.
    }
    if (mounted) setState(() => _loadingDocuments = false);
  }

  @override
  void dispose() {
    _name.dispose();
    _organisation.dispose();
    _phone.dispose();
    _areas.dispose();
    for (final row in _documents) {
      row.dispose();
    }
    super.dispose();
  }

  List<String> get _serviceAreas => _areas.text
      .split(',')
      .map((a) => a.trim())
      .where((a) => a.isNotEmpty)
      .toSet()
      .toList();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final phone = normaliseIndianMobile(_phone.text)!;
    final organisation = _organisation.text.trim().isEmpty
        ? null
        : _organisation.text.trim();

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await widget.repository.updateOperatorDetails(
          widget.existing!,
          name: _name.text.trim(),
          organisation: organisation,
          contactPhone: phone,
          serviceAreas: _serviceAreas,
        );
        await widget.repository.saveDocuments(
          widget.existing!.id,
          _documents
              .where((d) => d.label.text.trim().isNotEmpty)
              .map(
                (d) => {
                  'label': d.label.text.trim(),
                  'reference': d.reference.text.trim(),
                },
              )
              .toList(),
        );
      } else {
        await widget.repository.addOperator(
          name: _name.text.trim(),
          type: _type,
          organisation: organisation,
          contactPhone: phone,
          scopeId: _district!,
          serviceAreas: _serviceAreas,
        );
      }
      if (!mounted) return;
      AdminDialogs.showMessage(
        context,
        _isEdit
            ? tx('Operator updated.')
            : _type == OperatorType.government
            ? tx('Government operator added.')
            : 'Private operator added. Approve it to list it for citizens.',
        success: true,
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        AdminDialogs.showMessage(context, AdminDialogs.describe(error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? tx('Edit operator') : tx('Add tanker operator')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!_isEdit) ...[
              SegmentedButton<OperatorType>(
                segments: [
                  ButtonSegment(
                    value: OperatorType.government,
                    label: Text(tx('Government')),
                    icon: Icon(Icons.account_balance),
                  ),
                  ButtonSegment(
                    value: OperatorType.private,
                    label: Text(tx('Private')),
                    icon: Icon(Icons.storefront),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (value) =>
                    setState(() => _type = value.first),
              ),
              const SizedBox(height: 8),
              Text(
                _type == OperatorType.government
                    ? tx(
                        'Government operators you add are authorised '
                        'immediately.',
                      )
                    : 'Private operators start as pending and must be '
                          'approved before citizens can see their contact number.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: tx('Operator name'),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? tx('Enter at least 3 characters.')
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _organisation,
              decoration: InputDecoration(
                labelText: _type == OperatorType.government
                    ? tx('Department or office')
                    : 'Business name (optional)',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: tx('Contact mobile number'),
                prefixText: '+91 ',
                border: OutlineInputBorder(),
              ),
              validator: (v) => normaliseIndianMobile(v ?? '') == null
                  ? tx('Enter a valid 10-digit Indian mobile number.')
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
              items:
                  (widget.account.workingDistrict == null
                          ? DistrictScope.districts
                          : [widget.account.workingDistrict!])
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
              onChanged: _isEdit
                  ? null
                  : (value) => setState(() => _district = value),
              validator: (v) => v == null ? tx('Choose a district.') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _areas,
              decoration: InputDecoration(
                labelText: tx('Service areas'),
                helperText: tx(
                  'Talukas, villages or wards, separated by commas',
                ),
                border: OutlineInputBorder(),
              ),
            ),
            if (_isEdit) ...[
              const SizedBox(height: 24),
              Text(
                tx('Verification documents'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                tx(
                  'Record licence, permit or water source certificate numbers '
                  'you checked. These are visible only to officials and the '
                  'operator.',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              if (_loadingDocuments) const LinearProgressIndicator(),
              for (final row in _documents)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: row.label,
                          decoration: InputDecoration(
                            labelText: tx('Document'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: row.reference,
                          decoration: InputDecoration(labelText: tx('Number')),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => setState(() {
                          _documents.remove(row);
                          row.dispose();
                        }),
                      ),
                    ],
                  ),
                ),
              if (_documents.length < 10)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () =>
                        setState(() => _documents.add(_DocumentRow('', ''))),
                    icon: const Icon(Icons.add),
                    label: Text(tx('Add document')),
                  ),
                ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? tx('Save changes') : tx('Add operator')),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentRow {
  final TextEditingController label;
  final TextEditingController reference;

  _DocumentRow(String label, String reference)
    : label = TextEditingController(text: label),
      reference = TextEditingController(text: reference);

  void dispose() {
    label.dispose();
    reference.dispose();
  }
}
