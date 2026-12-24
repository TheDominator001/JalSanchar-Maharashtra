import 'dart:async';

import '../../../../core/l10n/strings.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../water_schedule/data/models/water_schedule_model.dart';
import '../../../water_schedule/data/repositories/water_schedule_repository.dart';
import '../../../water_schedule/data/supply_timing.dart';
import '../../data/models/managed_dam_model.dart';
import '../../data/models/official_account_model.dart';
import '../../data/repositories/managed_dam_repository.dart';

/// Creates or edits a water supply or dam release schedule.
///
/// New schedules are saved as drafts. Publishing is a separate, confirmed
/// action on the management screen.
class WaterScheduleFormScreen extends StatefulWidget {
  final OfficialAccountModel account;
  final WaterScheduleModel? existing;

  const WaterScheduleFormScreen({
    super.key,
    required this.account,
    this.existing,
  });

  @override
  State<WaterScheduleFormScreen> createState() =>
      _WaterScheduleFormScreenState();
}

class _WaterScheduleFormScreenState extends State<WaterScheduleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = WaterScheduleRepository();
  final _damRepository = ManagedDamRepository();
  final _dateFormat = DateFormat('d MMM yyyy');

  final _titleController = TextEditingController();
  final _areaController = TextEditingController();
  final _timingsController = TextEditingController();
  final _frequencyController = TextEditingController();
  final _notesController = TextEditingController();
  final _sourceController = TextEditingController();

  late WaterScheduleType _type;
  String? _scopeId;
  DateTime? _effectiveFrom;
  DateTime? _effectiveTo;
  String? _damId;
  String? _damName;

  List<ManagedDamModel> _dams = const [];
  StreamSubscription<List<ManagedDamModel>>? _damSubscription;
  bool _saving = false;

  /// Timing chosen from the clock, in minutes after midnight. Timings that
  /// do not fit a start and an end are typed in words instead.
  int? _startTime;
  int? _endTime;
  bool _timingInWords = false;

  /// Days between supplies, 0 for a frequency typed in words, or null.
  int? _interval;

  bool get _isEditing => widget.existing != null;

  List<String> get _availableScopes {
    if (widget.account.isPersonalAdministrator) {
      return DistrictScope.districts;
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
    _type = existing?.type ?? WaterScheduleType.waterSupply;
    _scopeId =
        existing?.scopeId ??
        (_availableScopes.length == 1 ? _availableScopes.first : null);
    _effectiveFrom = existing?.effectiveFrom;
    _effectiveTo = existing?.effectiveTo;
    _damId = existing?.damId;
    _damName = existing?.damName;

    _titleController.text = existing?.title ?? '';
    _areaController.text = existing?.areaDescription ?? '';
    _timingsController.text = existing?.timings ?? '';
    _frequencyController.text = existing?.frequency ?? '';

    final range = SupplyTiming.parseRange(existing?.timings);
    _startTime = range?.start;
    _endTime = range?.end == null ? null : range!.end! % (24 * 60);
    _timingInWords = existing?.timings != null && range == null;
    final days = SupplyTiming.parseInterval(existing?.frequency);
    _interval = days != null && days <= 7
        ? days
        : existing?.frequency == null
        ? null
        : 0;
    _notesController.text = existing?.notes ?? '';
    _sourceController.text = existing?.dataSource ?? '';

    _damSubscription = _damRepository
        .watchDams(
          scopeIds: widget.account.scopeIds,
          hasGlobalAccess: widget.account.isPersonalAdministrator,
        )
        .listen(
          (dams) {
            if (mounted) setState(() => _dams = dams);
          },
          onError: (_) {
            // The dam picker is optional; a load failure leaves it empty.
          },
        );
  }

  @override
  void dispose() {
    _damSubscription?.cancel();
    _titleController.dispose();
    _areaController.dispose();
    _timingsController.dispose();
    _frequencyController.dispose();
    _notesController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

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

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startTime : _endTime ?? _startTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 7, minute: 0)
          : TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null || !mounted) return;

    final minutes = picked.hour * 60 + picked.minute;
    setState(() {
      if (isStart) {
        _startTime = minutes;
      } else {
        _endTime = minutes;
      }
      // A supply cannot end at the minute it starts.
      if (_endTime == _startTime) _endTime = null;
    });
  }

  String? get _timingsText {
    if (_timingInWords) return _optional(_timingsController);
    final start = _startTime;
    return start == null ? null : SupplyTiming.formatRange(start, _endTime);
  }

  String? get _frequencyText => switch (_interval) {
    null => null,
    0 => _optional(_frequencyController),
    final days => SupplyTiming.formatInterval(days),
  };

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (_effectiveFrom == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(tx('Select a start date.'))),
      );
      return;
    }

    final scopeId = _scopeId ?? '';

    if (!widget.account.canAccessSectionScope(
      AdminSection.schedules,
      scopeId,
    )) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(tx('You are not authorized for this district.')),
        ),
      );
      return;
    }

    final schedule = WaterScheduleModel(
      id: widget.existing?.id ?? '',
      scopeId: scopeId,
      type: _type,
      title: _titleController.text.trim(),
      areaDescription: _optional(_areaController),
      damId: _type == WaterScheduleType.damRelease ? _damId : null,
      damName: _type == WaterScheduleType.damRelease ? _damName : null,
      effectiveFrom: _effectiveFrom!,
      effectiveTo: _effectiveTo,
      timings: _timingsText,
      frequency: _frequencyText,
      notes: _optional(_notesController),
      dataSource: _sourceController.text.trim(),
      status: widget.existing?.status ?? ScheduleStatus.draft,
    );

    final problems = schedule.validate();
    if (problems.isNotEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(problems.first)));
      return;
    }

    setState(() => _saving = true);

    try {
      if (_isEditing) {
        await _repository.update(schedule: schedule, uid: widget.account.uid);
      } else {
        await _repository.createDraft(
          schedule: schedule,
          uid: widget.account.uid,
        );
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? tx('Schedule updated.')
                : tx('Schedule saved as a draft.'),
          ),
        ),
      );
      navigator.pop();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save the schedule: $error')),
      );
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
    final damsInScope =
        _dams
            .where((dam) => _scopeId != null && dam.scopeId == _scopeId)
            .toList()
          ..sort((a, b) => a.damName.compareTo(b.damName));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? tx('Edit Schedule') : tx('Add Schedule')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.existing?.status == ScheduleStatus.published)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      tx(
                        'This schedule is published. Changes are visible to '
                        'citizens as soon as you save.',
                      ),
                    ),
                  ),
                ),
              ),
            DropdownButtonFormField<WaterScheduleType>(
              initialValue: _type,
              decoration: _decoration('Schedule type'),
              items: [
                for (final type in WaterScheduleType.values)
                  DropdownMenuItem(value: type, child: Text(type.label)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _type = value);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _scopeId,
              decoration: _decoration('District'),
              isExpanded: true,
              items: [
                for (final scope in _availableScopes)
                  DropdownMenuItem(value: scope, child: Text(scope)),
              ],
              validator: (value) =>
                  value == null ? tx('Select a district.') : null,
              onChanged: _isEditing
                  ? null
                  : (value) => setState(() {
                      _scopeId = value;
                      _damId = null;
                      _damName = null;
                    }),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _titleController,
              decoration: _decoration(
                'Title',
                hint: tx('For example: Alternate-day supply, Ward 5'),
              ),
              validator: (value) => (value ?? '').trim().length < 3
                  ? tx('Enter a title of at least 3 characters.')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _areaController,
              decoration: _decoration(
                'Area covered (optional)',
                hint: tx('Taluka, village, ward or locality'),
              ),
            ),
            if (_type == WaterScheduleType.damRelease) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: damsInScope.any((dam) => dam.damId == _damId)
                    ? _damId
                    : null,
                decoration: _decoration('Dam (optional)'),
                isExpanded: true,
                items: [
                  for (final dam in damsInScope)
                    DropdownMenuItem(
                      value: dam.damId,
                      child: Text(dam.damName, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  final dam = damsInScope
                      .where((item) => item.damId == value)
                      .firstOrNull;
                  setState(() {
                    _damId = dam?.damId;
                    _damName = dam?.damName;
                  });
                },
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isStart: true),
                    icon: const Icon(Icons.event_rounded),
                    label: Text(
                      _effectiveFrom == null
                          ? tx('Start date')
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
                          ? tx('End date (optional)')
                          : 'To ${_dateFormat.format(_effectiveTo!)}',
                    ),
                  ),
                ),
              ],
            ),
            if (_effectiveTo != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() => _effectiveTo = null),
                  child: Text(tx('Remove end date')),
                ),
              ),
            const SizedBox(height: 14),
            if (_timingInWords)
              TextFormField(
                controller: _timingsController,
                decoration: _decoration(
                  'Timings (optional)',
                  hint: tx('For example: 6:00 AM to 8:00 AM'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: true),
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(
                        _startTime == null
                            ? tx('Start time')
                            : SupplyTiming.formatTime(_startTime!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _startTime == null
                          ? null
                          : () => _pickTime(isStart: false),
                      icon: const Icon(Icons.timer_off_outlined),
                      label: Text(
                        _endTime == null
                            ? tx('End time (optional)')
                            : SupplyTiming.formatTime(_endTime!),
                      ),
                    ),
                  ),
                ],
              ),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (!_timingInWords && _startTime != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _startTime = null;
                      _endTime = null;
                    }),
                    child: Text(tx('Remove timing')),
                  ),
                TextButton(
                  onPressed: () =>
                      setState(() => _timingInWords = !_timingInWords),
                  child: Text(
                    _timingInWords
                        ? tx('Choose the time from a clock')
                        : tx('Write the timing in words'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<int?>(
              initialValue: _interval,
              isExpanded: true,
              decoration: _decoration(tx('How often')).copyWith(
                helperText: tx(
                  'With a start date, a start time and how often, the app shows citizens the day and time of the next supply.',
                ),
                helperMaxLines: 3,
              ),
              items: [
                DropdownMenuItem(value: null, child: Text(tx('Not given'))),
                for (var days = 1; days <= 7; days++)
                  DropdownMenuItem(
                    value: days,
                    child: Text(SupplyTiming.formatInterval(days)),
                  ),
                DropdownMenuItem(
                  value: 0,
                  child: Text(tx('Other (write in words)')),
                ),
              ],
              onChanged: (value) => setState(() => _interval = value),
            ),
            if (_interval == 0) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _frequencyController,
                decoration: _decoration(
                  'Frequency (optional)',
                  hint: tx('For example: Daily, alternate days'),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              decoration: _decoration('Notes (optional)'),
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _sourceController,
              decoration: _decoration(
                'Official source',
                hint: tx('Issuing office, order number or notice reference'),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? tx('Enter the official source of this schedule.')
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
