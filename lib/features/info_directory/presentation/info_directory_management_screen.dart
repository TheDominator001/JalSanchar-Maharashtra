import 'package:flutter/material.dart';

import '../../../core/l10n/strings.dart';

import '../../../core/scope/district_scope.dart';
import '../../admin/data/models/official_account_model.dart';
import '../../admin/presentation/widgets/admin_dialogs.dart';
import '../../admin/presentation/widgets/admin_feedback_state.dart';
import '../data/info_entry.dart';

/// Officials publish government scheme information and help contacts.
/// The State Administrator manages state-wide and district entries;
/// district administrators manage their own district.
class InfoDirectoryManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const InfoDirectoryManagementScreen({super.key, required this.account});

  @override
  State<InfoDirectoryManagementScreen> createState() =>
      _InfoDirectoryManagementScreenState();
}

class _InfoDirectoryManagementScreenState
    extends State<InfoDirectoryManagementScreen> {
  final _repository = InfoDirectoryRepository();
  late final String? _district = widget.account.workingDistrict;
  late final _stream = _repository.watchForOfficial(_district);

  Future<void> _edit([InfoEntry? entry]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _InfoForm(
          repository: _repository,
          existing: entry,
          ownDistrict: _district,
        ),
      ),
    );
  }

  Future<void> _withdraw(InfoEntry entry) async {
    final ok = await AdminDialogs.confirm(
      context,
      title: 'Withdraw "${entry.title}"?',
      message: tx('Citizens will no longer see this entry.'),
      action: 'Withdraw',
    );
    if (!ok) return;
    try {
      await _repository.withdraw(entry);
      if (mounted) {
        AdminDialogs.showMessage(context, 'Withdrawn.', success: true);
      }
    } catch (e) {
      if (mounted) AdminDialogs.showMessage(context, AdminDialogs.describe(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('Schemes and Help Contacts'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text(tx('Add entry')),
      ),
      body: StreamBuilder<List<InfoEntry>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AdminFeedbackState(
              icon: Icons.lock_outline,
              title: tx('Unable to load'),
              message: tx('Check your connection and permissions.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return AdminFeedbackState(
              icon: Icons.menu_book_outlined,
              title: tx('No entries yet'),
              message: tx(
                'Add scheme information and help contacts from official '
                'sources. Citizens see published entries.',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              for (final e in entries)
                Card(
                  child: ListTile(
                    leading: Icon(
                      e.kind == InfoKind.scheme
                          ? Icons.account_balance_outlined
                          : Icons.support_agent,
                    ),
                    title: Text(e.title),
                    subtitle: Text(
                      '${e.kind.label} · ${e.scopeId} · ${e.publicationStatus}',
                    ),
                    onTap: () => _edit(e),
                    trailing: e.isPublished
                        ? IconButton(
                            tooltip: tx('Withdraw'),
                            icon: const Icon(Icons.unpublished_outlined),
                            onPressed: () => _withdraw(e),
                          )
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoForm extends StatefulWidget {
  final InfoDirectoryRepository repository;
  final InfoEntry? existing;
  final String? ownDistrict;

  const _InfoForm({
    required this.repository,
    required this.existing,
    required this.ownDistrict,
  });

  @override
  State<_InfoForm> createState() => _InfoFormState();
}

class _InfoFormState extends State<_InfoForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late final _eligibility = TextEditingController(
    text: widget.existing?.eligibility,
  );
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _email = TextEditingController(text: widget.existing?.email);
  late final _website = TextEditingController(text: widget.existing?.website);
  late final _source = TextEditingController(
    text: widget.existing?.officialSource,
  );
  late InfoKind _kind = widget.existing?.kind ?? InfoKind.scheme;
  late String _scope =
      widget.existing?.scopeId ?? widget.ownDistrict ?? statewideScope;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _eligibility,
      _phone,
      _email,
      _website,
      _source,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool publish) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.repository.save(
        existing: widget.existing,
        kind: _kind,
        scopeId: _scope,
        title: _title.text,
        description: _description.text,
        eligibility: _eligibility.text,
        phone: _phone.text,
        email: _email.text,
        website: _website.text,
        officialSource: _source.text,
        publish: publish,
      );
      if (!mounted) return;
      AdminDialogs.showMessage(
        context,
        publish ? tx('Published.') : tx('Saved as draft.'),
        success: true,
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) AdminDialogs.showMessage(context, AdminDialogs.describe(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scopes = widget.ownDistrict == null
        ? [statewideScope, ...DistrictScope.districts]
        : [widget.ownDistrict!];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? tx('Add entry') : tx('Edit entry'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<InfoKind>(
              segments: [
                ButtonSegment(
                  value: InfoKind.scheme,
                  label: Text(tx('Scheme')),
                ),
                ButtonSegment(
                  value: InfoKind.contact,
                  label: Text(tx('Contact')),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => setState(() => _kind = v.first),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: scopes.contains(_scope) ? _scope : scopes.first,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tx('Applies to'),
                border: OutlineInputBorder(),
              ),
              items: scopes
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(
                        s == statewideScope ? tx('All of Maharashtra') : s,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _scope = v ?? _scope),
            ),
            const SizedBox(height: 12),
            _field(
              _title,
              _kind == InfoKind.scheme
                  ? tx('Scheme name')
                  : 'Office or service name',
              min: 3,
            ),
            _field(_description, tx('Description'), min: 10, lines: 4),
            if (_kind == InfoKind.scheme)
              _field(_eligibility, tx('Eligibility (optional)'), lines: 3),
            _field(
              _phone,
              tx('Phone (optional)'),
              keyboard: TextInputType.phone,
            ),
            _field(
              _email,
              tx('Email (optional)'),
              keyboard: TextInputType.emailAddress,
            ),
            _field(
              _website,
              tx('Official website (https://, optional)'),
              keyboard: TextInputType.url,
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isNotEmpty && !value.startsWith('https://')) {
                  return 'Use an https:// link.';
                }
                return null;
              },
            ),
            _field(
              _source,
              tx('Official source (department, notification or GR number)'),
              min: 3,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => _save(false),
                    child: Text(tx('Save draft')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : () => _save(true),
                    child: Text(tx('Publish')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    int min = 0,
    int lines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 2,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            validator ??
            (v) => (v?.trim().length ?? 0) < min
                ? 'Enter at least $min characters.'
                : null,
      ),
    );
  }
}
