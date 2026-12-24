import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../data/models/official_account_model.dart';
import '../../data/models/managed_dam_model.dart';
import '../../data/repositories/managed_dam_repository.dart';
import '../../data/repositories/dam_measurement_repository.dart';
import '../../../dams/data/models/dam_measurement_model.dart';

class MeasurementEntryScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const MeasurementEntryScreen({super.key, required this.account});

  @override
  State<MeasurementEntryScreen> createState() => _MeasurementEntryScreenState();
}

class _MeasurementEntryScreenState extends State<MeasurementEntryScreen> {
  final _formKey = GlobalKey<FormState>();

  final _damRepository = ManagedDamRepository();
  final _measurementRepository = DamMeasurementRepository();

  ManagedDamModel? _selectedDam;
  DateTime _measuredAt = DateTime.now();

  bool _saving = false;

  final Map<String, TextEditingController> _controllers = {};

  final Map<String, String> _fieldLabels = {
    'waterLevelMeters': 'Water Level (Metres)',
    'waterLevelFeet': 'Water Level (Feet)',
    'liveStorageMcm': 'Live Storage (MCM)',
    'grossStorageMcm': 'Gross Storage (MCM)',
    'storagePercentage': 'Storage Percentage (%)',
    'previousYearStorageMcm': 'Previous Year Storage (MCM)',
    'previousYearStoragePercentage': 'Previous Year Storage (%)',
    'dailyRainfallMm': 'Daily Rainfall (mm)',
    'cumulativeRainfallMm': 'Cumulative Rainfall (mm)',
    'evaporationMm': 'Evaporation (mm)',
    'inflowCusecs': 'Inflow (Cusecs)',
    'cumulativeInflowMcm': 'Cumulative Inflow (MCM)',
    'cumulativeOutflowMcm': 'Cumulative Outflow (MCM)',
    'rightCanalDischargeCusecs': 'Right Canal Discharge (Cusecs)',
    'leftCanalDischargeCusecs': 'Left Canal Discharge (Cusecs)',
    'hydropowerDischargeCusecs': 'Hydropower Discharge (Cusecs)',
    'spillwayDischargeCusecs': 'Spillway Discharge (Cusecs)',
  };

  @override
  void initState() {
    super.initState();

    for (final key in _fieldLabels.keys) {
      _controllers[key] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _number(String key) {
    final text = _controllers[key]!.text.trim();

    if (text.isEmpty) return null;

    return double.tryParse(text);
  }

  String? _validateNumber(String? value) {
    if (value == null || value.trim().isEmpty) return null;

    final number = double.tryParse(value.trim());

    if (number == null || !number.isFinite) {
      return 'Enter a valid number';
    }

    if (number < 0) {
      return 'Value cannot be negative';
    }

    return null;
  }

  Future<void> _chooseDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _measuredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_measuredAt),
    );

    if (time == null || !mounted) return;

    setState(() {
      _measuredAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _saveMeasurement() async {
    if (!_formKey.currentState!.validate()) return;

    final dam = _selectedDam;

    if (dam == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tx('Please select a dam first.'))));
      return;
    }

    if (!widget.account.canAccessScope(dam.scopeId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('You do not have access to this dam scope.')),
        ),
      );
      return;
    }

    if (dam.scopeId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('This dam has no administrative scope assigned.')),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final measurement = DamMeasurementModel(
        measurementId: '',
        damId: dam.damId,
        measuredAt: _measuredAt,
        waterLevelMeters: _number('waterLevelMeters'),
        waterLevelFeet: _number('waterLevelFeet'),
        liveStorageMcm: _number('liveStorageMcm'),
        grossStorageMcm: _number('grossStorageMcm'),
        storagePercentage: _number('storagePercentage'),
        previousYearStorageMcm: _number('previousYearStorageMcm'),
        previousYearStoragePercentage: _number('previousYearStoragePercentage'),
        dailyRainfallMm: _number('dailyRainfallMm'),
        cumulativeRainfallMm: _number('cumulativeRainfallMm'),
        evaporationMm: _number('evaporationMm'),
        inflowCusecs: _number('inflowCusecs'),
        cumulativeInflowMcm: _number('cumulativeInflowMcm'),
        cumulativeOutflowMcm: _number('cumulativeOutflowMcm'),
        rightCanalDischargeCusecs: _number('rightCanalDischargeCusecs'),
        leftCanalDischargeCusecs: _number('leftCanalDischargeCusecs'),
        hydropowerDischargeCusecs: _number('hydropowerDischargeCusecs'),
        spillwayDischargeCusecs: _number('spillwayDischargeCusecs'),
        dataSource: 'Jal Sanchar Admin Portal',
        verificationStatus: 'pending',
        recordedBy: widget.account.uid,
        verifiedAt: null,
      );

      await _measurementRepository.addMeasurement(
        measurement: measurement,
        scopeId: dam.scopeId,
        recordedBy: widget.account.uid,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('Measurement saved. It is pending verification.')),
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save measurement: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _numberField(String key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: _controllers[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: _validateNumber,
        decoration: InputDecoration(
          labelText: _fieldLabels[key],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasGlobalAccess = widget.account.isPersonalAdministrator;

    return Scaffold(
      appBar: AppBar(title: Text(tx('Add Dam Measurement'))),
      body: StreamBuilder<List<ManagedDamModel>>(
        stream: _damRepository.watchDams(
          scopeIds: widget.account.scopeIds,
          hasGlobalAccess: hasGlobalAccess,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load dams: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final dams = snapshot.data!;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  tx(
                    'Record official reservoir measurements. '
                    'Saved records remain unpublished until verified '
                    'and approved.',
                  ),
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),

                _sectionTitle('Select Dam', Icons.water),

                DropdownButtonFormField<ManagedDamModel>(
                  initialValue: _selectedDam,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tx('Dam'),
                    border: OutlineInputBorder(),
                  ),
                  items: dams.map((dam) {
                    return DropdownMenuItem(
                      value: dam,
                      child: Text(
                        '${dam.damName} (${dam.district})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (dam) {
                    setState(() => _selectedDam = dam);
                  },
                  validator: (value) =>
                      value == null ? tx('Please select a dam') : null,
                ),

                _sectionTitle('Measurement Date', Icons.calendar_month),

                OutlinedButton.icon(
                  onPressed: _chooseDateTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    '${_measuredAt.day.toString().padLeft(2, '0')}/'
                    '${_measuredAt.month.toString().padLeft(2, '0')}/'
                    '${_measuredAt.year}  '
                    '${TimeOfDay.fromDateTime(_measuredAt).format(context)}',
                  ),
                ),

                _sectionTitle('Water Level', Icons.height),
                _numberField('waterLevelMeters'),
                _numberField('waterLevelFeet'),

                _sectionTitle('Storage Details', Icons.storage),
                _numberField('liveStorageMcm'),
                _numberField('grossStorageMcm'),
                _numberField('storagePercentage'),
                _numberField('previousYearStorageMcm'),
                _numberField('previousYearStoragePercentage'),

                _sectionTitle('Rainfall and Evaporation', Icons.cloud),
                _numberField('dailyRainfallMm'),
                _numberField('cumulativeRainfallMm'),
                _numberField('evaporationMm'),

                _sectionTitle('Water Inflow and Outflow', Icons.waves),
                _numberField('inflowCusecs'),
                _numberField('cumulativeInflowMcm'),
                _numberField('cumulativeOutflowMcm'),

                _sectionTitle('Canal and Power Discharge', Icons.bolt),
                _numberField('rightCanalDischargeCusecs'),
                _numberField('leftCanalDischargeCusecs'),
                _numberField('hydropowerDischargeCusecs'),
                _numberField('spillwayDischargeCusecs'),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.fill(Colors.orange.withValues(alpha: 0.10)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.line(
                        Colors.orange.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppTheme.ink(Colors.orange),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tx(
                            'This record will be saved as Pending Verification '
                            'and Draft. It will not appear in the citizen app '
                            'until the official verification and publication '
                            'process is completed.',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _saveMeasurement,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      _saving ? tx('Saving...') : tx('Save Measurement'),
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}
