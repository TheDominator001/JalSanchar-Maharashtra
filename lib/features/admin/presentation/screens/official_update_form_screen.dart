import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../announcements/data/models/official_update_model.dart';
import '../../../announcements/data/repositories/official_update_repository.dart';
import '../../data/models/official_account_model.dart';

/// Creates or edits an announcement or important notice.
///
/// New records are saved as drafts. Publishing is a separate, confirmed
/// action on the management screen.
class OfficialUpdateFormScreen extends StatefulWidget {
  final OfficialAccountModel account;
  final OfficialUpdateModel? existing;

  const OfficialUpdateFormScreen({
    super.key,
    required this.account,
    this.existing,
  });

  @override
  State<OfficialUpdateFormScreen> createState() =>
      _OfficialUpdateFormScreenState();
}

class _OfficialUpdateFormScreenState extends State<OfficialUpdateFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = OfficialUpdateRepository();
  final _dateFormat = DateFormat('d MMM yyyy');

  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _areaController = TextEditingController();
  final _sourceController = TextEditingController();

  late OfficialUpdateKind _kind;
  late String _category;
  late OfficialUpdatePriority _priority;
  String? _scopeId;
  DateTime? _effectiveFrom;
  DateTime? _effectiveTo;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  /// The State Administrator may publish state-wide or to any district.
  /// Other officials publish only to their own scopes.
  List<String> get _availableScopes {
    if (widget.account.isStateAdministrator) {
      return [OfficialUpdateModel.statewideScope, ...DistrictScope.districts];
    }

    return widget.account.scopeIds
        .where((scope) => scope.trim().isNotEmpty && scope != '*')
        .toList()
      ..sort();
  }

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;
    _kind = existing?.kind ?? OfficialUpdateKind.announcement;
    _category = existing?.category ?? _kind.categories.keys.first;
    _priority = existing?.priority ?? OfficialUpdatePriority.normal;
    _scopeId =
        existing?.scopeId ??
        (_availableScopes.length == 1 ? _availableScopes.first : null);
    _effectiveFrom = existing?.effectiveFrom;
    _effectiveTo = existing?.effectiveTo;

    _titleController.text = existing?.title ?? '';
    _messageController.text = existing?.message ?? '';
    _areaController.text = existing?.areaDescription ?? '';
    _sourceController.text = existing?.dataSource ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _areaController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  String _scopeLabel(String scope) =>
      scope == OfficialUpdateModel.statewideScope ? tx('State-wide') : scope;

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_effectiveFrom ?? DateTime.now())
        : (_effectiveTo ?? _effectiveFrom ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
    );

    if (picked == null) return;

    setState(() {
      if (isStart) {
        _effectiveFrom = picked;
      } else {
        _effectiveTo = picked;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final scopeId = _scopeId ?? '';

    final canUseScope =
        (widget.account.isStateAdministrator &&
            scopeId == OfficialUpdateModel.statewideScope) ||
        widget.account.canAccessSectionScope(
          AdminSection.announcements,
          scopeId,
        );

    if (!canUseScope) {
      messenger.showSnackBar(
        SnackBar(content: Text(tx('You are not authorized for this area.'))),
      );
      return;
    }

    final areaText = _areaController.text.trim();

    final update = OfficialUpdateModel(
      id: widget.existing?.id ?? '',
      kind: _kind,
      scopeId: scopeId,
      category: _category,
      priority: _priority,
      title: _titleController.text.trim(),
      message: _messageController.text.trim(),
      areaDescription: areaText.isEmpty ? null : areaText,
      effectiveFrom: _effectiveFrom,
      effectiveTo: _effectiveTo,
      dataSource: _sourceController.text.trim(),
      status: widget.existing?.status ?? UpdateStatus.draft,
    );

    final problems = update.validate();
    if (problems.isNotEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(problems.first)));
      return;
    }

    setState(() => _saving = true);

    try {
      if (_isEditing) {
        await _repository.update(update: update, uid: widget.account.uid);
      } else {
        await _repository.createDraft(update: update, uid: widget.account.uid);
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEditing ? tx('Saved.') : tx('Saved as a draft.')),
        ),
      );
      navigator.pop();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Could not save: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit ${_kind.label}' : tx('Add Announcement or Notice'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.existing?.status == UpdateStatus.published)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      tx(
                        'This is published. Changes are visible to citizens as '
                        'soon as you save.',
                      ),
                    ),
                  ),
                ),
              ),
            SegmentedButton<OfficialUpdateKind>(
              segments: [
                for (final kind in OfficialUpdateKind.values)
                  ButtonSegment(value: kind, label: Text(kind.label)),
              ],
              selected: {_kind},
              onSelectionChanged: _isEditing
                  ? null
                  : (selection) => setState(() {
                      _kind = selection.first;
                      _category = _kind.categories.keys.first;
                    }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _scopeId,
              decoration: _decoration('Area'),
              isExpanded: true,
              items: [
                for (final scope in _availableScopes)
                  DropdownMenuItem(
                    value: scope,
                    child: Text(_scopeLabel(scope)),
                  ),
              ],
              validator: (value) =>
                  value == null ? tx('Select an area.') : null,
              onChanged: _isEditing
                  ? null
                  : (value) => setState(() => _scopeId = value),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: ValueKey(_kind),
              initialValue: _category,
              decoration: _decoration('Category'),
              items: [
                for (final entry in _kind.categories.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<OfficialUpdatePriority>(
              initialValue: _priority,
              decoration: _decoration('Priority'),
              items: [
                for (final priority in OfficialUpdatePriority.values)
                  DropdownMenuItem(
                    value: priority,
                    child: Text(priority.label),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _priority = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _titleController,
              decoration: _decoration('Title'),
              validator: (value) => (value ?? '').trim().length < 3
                  ? tx('Enter a title of at least 3 characters.')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _messageController,
              decoration: _decoration('Message'),
              maxLines: 6,
              validator: (value) => (value ?? '').trim().length < 10
                  ? tx('Enter a message of at least 10 characters.')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _areaController,
              decoration: _decoration(
                'Affected locality (optional)',
                hint: tx('Taluka, village, ward or locality'),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isStart: true),
                    icon: const Icon(Icons.event_rounded),
                    label: Text(
                      _effectiveFrom == null
                          ? tx('Effective from (optional)')
                          : 'From ${_dateFormat.format(_effectiveFrom!)}',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isStart: false),
                    icon: const Icon(Icons.event_available_rounded),
                    label: Text(
                      _effectiveTo == null
                          ? tx('Until (optional)')
                          : 'To ${_dateFormat.format(_effectiveTo!)}',
                    ),
                  ),
                ),
              ],
            ),
            if (_effectiveFrom != null || _effectiveTo != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() {
                    _effectiveFrom = null;
                    _effectiveTo = null;
                  }),
                  child: Text(tx('Clear dates')),
                ),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _sourceController,
              decoration: _decoration(
                'Issued by',
                hint: tx('Issuing office, order number or notice reference'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? tx('Enter the issuing office or reference.')
                  : null,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_saving ? tx('Saving...') : tx('Save')),
            ),
          ],
        ),
      ),
    );
  }
}
