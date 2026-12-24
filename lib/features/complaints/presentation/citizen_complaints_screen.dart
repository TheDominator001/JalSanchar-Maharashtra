import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../core/services/maharashtra_location_service.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../../shared/widgets/jal_ui.dart';
import '../../citizen/presentation/citizen_sign_in.dart';
import '../data/complaint_repository.dart';
import 'complaint_media_widgets.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/settings/app_settings.dart';

IconData categoryIcon(ComplaintCategory c) => switch (c) {
  ComplaintCategory.noSupply => Icons.water_drop_outlined,
  ComplaintCategory.irregularSupply => Icons.schedule_rounded,
  ComplaintCategory.lowPressure => Icons.speed_rounded,
  ComplaintCategory.waterQuality => Icons.science_outlined,
  ComplaintCategory.leakage => Icons.plumbing_rounded,
  ComplaintCategory.damagedRoad => Icons.add_road_rounded,
  ComplaintCategory.tapConnection => Icons.water_damage_outlined,
  ComplaintCategory.tankerDelay => Icons.local_shipping_outlined,
  ComplaintCategory.billing => Icons.receipt_long_outlined,
  ComplaintCategory.other => Icons.more_horiz_rounded,
};

Color statusColor(ComplaintStatus s) => switch (s) {
  ComplaintStatus.submitted => AppTheme.orange,
  ComplaintStatus.inProgress => AppTheme.water,
  ComplaintStatus.resolved => AppTheme.green,
  ComplaintStatus.rejected => AppTheme.red,
  ComplaintStatus.closed => Colors.blueGrey,
};

/// Citizens register water complaints by filling a form or by recording
/// their voice, add photos, and track official responses
/// (module 18). They are not asked for their name or mobile number.
class CitizenComplaintsScreen extends StatelessWidget {
  const CitizenComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StatusBarStrip(
        child: CitizenAuthGate(
          purpose: 'register and track complaints',
          builder: (context, user) => ComplaintFlow(uid: user.uid),
        ),
      ),
    );
  }
}

enum _Mode { form, recording }

class ComplaintFlow extends StatefulWidget {
  final String uid;

  const ComplaintFlow({super.key, required this.uid});

  @override
  State<ComplaintFlow> createState() => _ComplaintFlowState();
}

class _ComplaintFlowState extends State<ComplaintFlow> {
  late final _repository = ComplaintRepository();
  final _picker = ImagePicker();
  final _detailsKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _details = TextEditingController();

  _Mode _mode = _Mode.form;
  int _step = 0;
  ComplaintCategory? _category;
  bool _urban = false;

  List<MaharashtraLocation> _districts = [];
  List<MaharashtraLocation> _talukas = [];
  List<MaharashtraLocation> _villages = [];
  List<MaharashtraLocation> _urbanBodies = [];
  List<MaharashtraLocation> _wards = [];
  MaharashtraLocation? _district;
  MaharashtraLocation? _taluka;
  MaharashtraLocation? _village;
  MaharashtraLocation? _urbanBody;
  MaharashtraLocation? _ward;

  final List<PendingMedia> _media = [];
  bool _saving = false;
  String? _progress;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  @override
  void dispose() {
    _address.dispose();
    _details.dispose();
    super.dispose();
  }

  MaharashtraLocation? _find(List<MaharashtraLocation> list, String? code) {
    if (code == null) return null;
    for (final item in list) {
      if (item.code == code) return item;
    }
    return null;
  }

  /// Loads the LGD lists and pre-selects the citizen's saved area.
  Future<void> _loadLocations() async {
    final saved = await SelectedAreaStorage.getSavedArea();
    final districts = await MaharashtraLocationService.getDistricts();
    if (!mounted) return;
    setState(() {
      _districts = districts;
      _urban = saved['type'] == 'Urban';
    });
    final district = _find(districts, saved['districtCode']);
    if (district == null) return;
    await _selectDistrict(district);
    if (_urban) {
      final body = _find(_urbanBodies, saved['urbanBodyCode']);
      if (body != null) {
        await _selectUrbanBody(body);
        setState(() => _ward = _find(_wards, saved['wardCode']));
      }
    } else {
      final taluka = _find(_talukas, saved['talukaCode']);
      if (taluka != null) {
        await _selectTaluka(taluka);
        setState(() => _village = _find(_villages, saved['villageCode']));
      }
    }
  }

  Future<void> _selectDistrict(MaharashtraLocation district) async {
    setState(() {
      _district = district;
      _taluka = _village = _urbanBody = _ward = null;
      _talukas = _villages = _urbanBodies = _wards = [];
    });
    final talukas = await MaharashtraLocationService.getTalukas(district.code);
    final bodies = await MaharashtraLocationService.getUrbanLocalBodies(
      districtCode: district.code,
    );
    if (!mounted) return;
    setState(() {
      _talukas = talukas;
      _urbanBodies = bodies;
    });
  }

  Future<void> _selectTaluka(MaharashtraLocation taluka) async {
    setState(() {
      _taluka = taluka;
      _village = null;
      _villages = [];
    });
    final villages = await MaharashtraLocationService.getVillages(
      districtCode: _district!.code,
      talukaCode: taluka.code,
    );
    if (mounted) setState(() => _villages = villages);
  }

  Future<void> _selectUrbanBody(MaharashtraLocation body) async {
    setState(() {
      _urbanBody = body;
      _ward = null;
      _wards = [];
    });
    final wards = await MaharashtraLocationService.getWards(body.code);
    if (mounted) setState(() => _wards = wards);
  }

  String get _locationText {
    final parts = _urban
        ? [_ward?.nameEnglish, _urbanBody?.nameEnglish, _district?.nameEnglish]
        : [_village?.nameEnglish, _taluka?.nameEnglish, _district?.nameEnglish];
    final address = _address.text.trim();
    return [
      if (address.isNotEmpty) address,
      ...parts.whereType<String>(),
    ].join(', ');
  }

  bool get _hasVoiceNote => _media.any((m) => m.kind == MediaKind.audio);

  void _next() {
    if (!_detailsKey.currentState!.validate()) return;
    if (_mode == _Mode.recording && !_hasVoiceNote) {
      _snack(tx('Record your complaint before going to the next step.'));
      return;
    }
    setState(() => _step = 1);
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addMedia(MediaKind kind, ImageSource source) async {
    if (_media.length >= ComplaintRepository.maxAttachments) {
      _snack(
        'You can attach up to ${ComplaintRepository.maxAttachments} files.',
      );
      return;
    }
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 60,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (picked == null) return;
      final file = File(picked.path);
      final size = await file.length();
      if (size > MediaKind.maxBytes) {
        _snack(
          '${kind.label} is too large. The limit is '
          '${formatBytes(MediaKind.maxBytes)}.',
        );
        return;
      }
      setState(() => _media.add(PendingMedia(kind, file, size)));
    } catch (_) {
      _snack(tx('Could not open the camera or gallery.'));
    }
  }

  void _addVoice(PendingMedia media) {
    setState(() {
      _media.removeWhere((m) => m.kind == MediaKind.audio);
      _media.insert(0, media);
    });
  }

  Future<void> _submit() async {
    final scopeId = DistrictScope.fromName(_district?.nameEnglish);
    if (scopeId == null) {
      _snack(tx('Choose your district.'));
      return;
    }
    final details = _details.text.trim();
    final description = _mode == _Mode.recording
        ? 'Voice complaint recorded in the app.'
              '${details.isEmpty ? '' : ' $details'}'
        : details;

    setState(() {
      _saving = true;
      _progress = _media.isEmpty ? null : 'Sending your files...';
    });
    try {
      // The Gram Panchayat that covers the village, so the complaint
      // reaches its officer first.
      String? gramPanchayat;
      final district = _district;
      if (!_urban && district != null && _taluka != null && _village != null) {
        final gps = await MaharashtraLocationService.getGramPanchayats(
          districtCode: district.code,
          talukaCode: _taluka!.code,
          villageCode: _village!.code,
        );
        if (gps.isNotEmpty) gramPanchayat = gps.first.code;
      }
      final reference = await _repository.submit(
        uid: widget.uid,
        scopeId: scopeId,
        locationText: _locationText,
        category: _category!,
        description: description,
        submissionMode: _mode == _Mode.recording ? 'recording' : 'form',
        areaType: _urban ? 'urban' : 'rural',
        talukaCode: _urban ? null : _taluka?.code,
        villageCode: _urban ? null : _village?.code,
        gramPanchayatCode: gramPanchayat,
        urbanBodyCode: _urban ? _urbanBody?.code : null,
        wardCode: _urban ? _ward?.code : null,
        media: List.of(_media),
      );
      if (!mounted) return;
      await _showSuccess(reference);
      setState(() {
        _media.clear();
        _details.clear();
        _category = null;
        _step = 0;
      });
    } catch (_) {
      _snack(
        _media.isEmpty
            ? tx('Could not submit the complaint. Please try again.')
            : 'Could not send the complaint with its files. Check your '
                  'internet and try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _showSuccess(String reference) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.check_circle_rounded,
          color: AppTheme.ink(AppTheme.green),
          size: 56,
        ),
        title: Text(tx('Complaint registered')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tx('Your reference number is')),
            const SizedBox(height: 6),
            SelectableText(
              reference,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink(AppTheme.dark),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tx('You will get a notification when officials respond.'),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tx('OK')),
          ),
        ],
      ),
    );
  }

  void _openMyComplaints() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MyComplaintsScreen(uid: widget.uid),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _hero(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _stepper(),
              const SizedBox(height: 14),
              if (_step == 0) _detailsStep() else _mediaStep(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _hero() {
    return CurvedHeader(
      bottomPadding: 18,
      overlap: 28,
      footer: _modeSwitch(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx('Jal Sanchar'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      tr('complaint.title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (AppSettings.language.value == 'en')
                      const Text(
                        'तक्रार नोंदवा',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: AppTheme.fill(
                    Colors.white.withValues(alpha: 0.15),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _openMyComplaints,
                icon: const Icon(Icons.track_changes_rounded, size: 18),
                label: Text(tx('Track')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  tx(
                    'No regular water supply, a damaged pipeline, dirty water or '
                    'any other drinking water problem? Register it here and '
                    'your local water office will respond.',
                  ),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ),
              SizedBox(width: 10),
              _HeroArt(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeSwitch() {
    Widget button(_Mode mode, IconData icon, String label) {
      final selected = _mode == mode;
      return Expanded(
        child: Material(
          color: AppTheme.fill(selected ? AppTheme.orange : Colors.white),
          borderRadius: BorderRadius.circular(16),
          elevation: 2,
          shadowColor: Colors.black26,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _saving
                ? null
                : () => setState(() {
                    _mode = mode;
                    _step = 0;
                  }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: AppTheme.ink(
                      selected ? Colors.white : AppTheme.orange,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                      color: AppTheme.ink(
                        selected ? Colors.white : AppTheme.terracotta,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        button(_Mode.form, Icons.description_rounded, tr('complaint.fillForm')),
        const SizedBox(width: 12),
        button(
          _Mode.recording,
          Icons.record_voice_over_rounded,
          tr('complaint.recording'),
        ),
      ],
    );
  }

  Widget _stepper() {
    Widget dot(int index, IconData icon, String label) {
      final active = _step >= index;
      return Column(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppTheme.fill(
                active ? AppTheme.teal : const Color(0xFFD3E0CE),
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: AppTheme.ink(active ? AppTheme.teal : AppTheme.muted),
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: dot(
            0,
            _mode == _Mode.form ? Icons.person_pin_circle_rounded : Icons.mic,
            _mode == _Mode.form ? tx('Details') : tx('Voice & place'),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(top: 19),
            height: 3,
            color: AppTheme.fill(
              _step >= 1 ? AppTheme.teal : const Color(0xFFD3E0CE),
            ),
          ),
        ),
        Expanded(
          child: dot(1, Icons.photo_camera_rounded, tx('Photo & Voice')),
        ),
      ],
    );
  }

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.fill(Colors.white),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppTheme.line(const Color(0xFFDCE8D8))),
    ),
    child: child,
  );

  Widget _cardTitle(IconData icon, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: AppTheme.fill(AppTheme.teal),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink(AppTheme.dark),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.ink(AppTheme.muted),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _label(String text, {bool required = true}) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text.rich(
      TextSpan(
        text: text,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: AppTheme.ink(AppTheme.red)),
            ),
        ],
      ),
    ),
  );

  Widget _locationDropdown({
    required IconData icon,
    required String hint,
    required List<MaharashtraLocation> items,
    required MaharashtraLocation? value,
    required ValueChanged<MaharashtraLocation> onChanged,
    bool required = true,
  }) {
    return DropdownButtonFormField<MaharashtraLocation>(
      key: ValueKey('$hint-${value?.code}-${items.length}'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: AppTheme.ink(AppTheme.primary)),
        hintText: items.isEmpty ? tx('Choose the one above first') : hint,
      ),
      items: [
        for (final item in items)
          DropdownMenuItem(
            value: item,
            child: Text(
              item.nameLocal.isEmpty || item.nameLocal == item.nameEnglish
                  ? item.nameEnglish
                  : '${item.nameEnglish} (${item.nameLocal})',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: items.isEmpty ? null : (v) => onChanged(v!),
      validator: (v) => required && v == null ? tx('Please choose.') : null,
    );
  }

  Widget _detailsStep() {
    final recording = _mode == _Mode.recording;
    return Form(
      key: _detailsKey,
      child: _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardTitle(
              recording ? Icons.mic_rounded : Icons.edit_note_rounded,
              recording ? tx('Record your complaint') : tx('Complaint details'),
              recording
                  ? tx(
                      'Say what the problem is and since when. Then choose '
                      'the place.',
                    )
                  : tx('Fill in the details below correctly.'),
            ),
            if (recording) ...[
              VoiceRecorder(onRecorded: _addVoice),
              for (final m in _media.where((m) => m.kind == MediaKind.audio))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: PendingMediaTile(
                    media: m,
                    onRemove: () => setState(() => _media.remove(m)),
                  ),
                ),
            ],
            _label(tx('Type of problem')),
            DropdownButtonFormField<ComplaintCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(
                prefixIcon: Icon(
                  _category == null
                      ? Icons.report_problem_outlined
                      : categoryIcon(_category!),
                  color: AppTheme.ink(AppTheme.primary),
                ),
                hintText: tx('Choose the problem'),
              ),
              items: [
                for (final c in ComplaintCategory.values)
                  DropdownMenuItem(value: c, child: Text(tx(c.label))),
              ],
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? tx('Please choose.') : null,
            ),
            _label(tx('Area type')),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.agriculture_rounded),
                  label: Text(tx('Village')),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.location_city_rounded),
                  label: Text(tx('City / Town')),
                ),
              ],
              selected: {_urban},
              onSelectionChanged: (v) => setState(() => _urban = v.first),
            ),
            _label(tx('District')),
            _locationDropdown(
              icon: Icons.map_outlined,
              hint: tx('Choose district'),
              items: _districts,
              value: _district,
              onChanged: _selectDistrict,
            ),
            if (!_urban) ...[
              _label(tx('Taluka')),
              _locationDropdown(
                icon: Icons.account_tree_outlined,
                hint: tx('Choose taluka'),
                items: _talukas,
                value: _taluka,
                onChanged: _selectTaluka,
              ),
              _label(tx('Village')),
              _locationDropdown(
                icon: Icons.home_work_outlined,
                hint: tx('Choose village'),
                items: _villages,
                value: _village,
                onChanged: (v) => setState(() => _village = v),
              ),
            ] else ...[
              _label(tx('City or town')),
              _locationDropdown(
                icon: Icons.location_city_outlined,
                hint: tx('Choose municipal body'),
                items: _urbanBodies,
                value: _urbanBody,
                onChanged: _selectUrbanBody,
              ),
              _label(tx('Ward'), required: false),
              _locationDropdown(
                icon: Icons.grid_view_rounded,
                hint: tx('Choose ward'),
                items: _wards,
                value: _ward,
                required: false,
                onChanged: (v) => setState(() => _ward = v),
              ),
            ],
            _label(tx('Address or nearby landmark')),
            TextFormField(
              controller: _address,
              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.place_outlined,
                  color: AppTheme.ink(AppTheme.primary),
                ),
                hintText: tx('Lane, locality or nearby place'),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? tx('Enter the place of the problem.')
                  : null,
            ),
            _label(
              recording
                  ? tx('Anything to add in writing')
                  : 'Describe the problem',
              required: !recording,
            ),
            TextFormField(
              controller: _details,
              minLines: 3,
              maxLines: 6,
              maxLength: 1500,
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(
                    Icons.notes_rounded,
                    color: AppTheme.ink(AppTheme.primary),
                  ),
                ),
                hintText: recording
                    ? tx('Optional')
                    : 'What is the problem and since when?',
              ),
              validator: (v) =>
                  !recording && (v == null || v.trim().length < 10)
                  ? tx('Write at least 10 characters.')
                  : null,
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: _next,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(tx('Next: Photo & Voice')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mediaStep() {
    Widget pick(IconData icon, String label, Color color, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: _saving ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.fill(color.withValues(alpha: 0.08)),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.line(color.withValues(alpha: 0.4)),
              ),
            ),
            child: Column(
              children: [
                Icon(icon, color: AppTheme.ink(color), size: 28),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink(color),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle(
            Icons.photo_camera_rounded,
            'Photo and voice',
            'Optional. Up to ${ComplaintRepository.maxAttachments} files. '
                'Only you and the officials handling your complaint can '
                'see them.',
          ),
          Row(
            children: [
              pick(
                Icons.photo_camera_rounded,
                'Take\nphoto',
                AppTheme.primary,
                () => _addMedia(MediaKind.photo, ImageSource.camera),
              ),
              const SizedBox(width: 8),
              pick(
                Icons.photo_library_rounded,
                'Photo from\ngallery',
                AppTheme.teal,
                () => _addMedia(MediaKind.photo, ImageSource.gallery),
              ),
            ],
          ),
          if (_mode == _Mode.form) ...[
            const SizedBox(height: 14),
            Text(
              tx('Voice note (optional)'),
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            VoiceRecorder(
              onRecorded: _addVoice,
              maxLength: const Duration(minutes: 2),
            ),
          ],
          const SizedBox(height: 14),
          for (final m in _media)
            PendingMediaTile(
              media: m,
              onRemove: () => setState(() => _media.remove(m)),
            ),
          if (_progress != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _progress!,
                style: TextStyle(color: AppTheme.ink(AppTheme.primary)),
              ),
            ),
          if (_saving) const LinearProgressIndicator(),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton(
                onPressed: _saving ? null : () => setState(() => _step = 0),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(tx('Back')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.fill(AppTheme.green),
                  ),
                  onPressed: _saving ? null : _submit,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(tx('Submit complaint')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      width: 76,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppTheme.fill(Colors.white.withValues(alpha: 0.16)),
              shape: BoxShape.circle,
            ),
          ),
          const Center(
            child: Icon(Icons.plumbing_rounded, color: Colors.white, size: 40),
          ),
          Positioned(
            right: 2,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppTheme.fill(AppTheme.orange),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.priority_high_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The citizen's own complaints with their status and official responses.
class MyComplaintsScreen extends StatelessWidget {
  final String uid;
  final ComplaintRepository? repository;

  const MyComplaintsScreen({super.key, required this.uid, this.repository});

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ComplaintRepository();
    final format = DateFormat('d MMM yyyy, h:mm a');
    return Scaffold(
      appBar: AppBar(title: Text(tx('My Complaints'))),
      body: StreamBuilder<List<Complaint>>(
        stream: repo.watchMine(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(tx('Unable to load your complaints.')));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final complaints = snapshot.data!;
          final open = complaints.where((c) => c.status.isOpen).length;
          final resolved = complaints
              .where((c) => c.status == ComplaintStatus.resolved)
              .length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _CountRow(
                total: complaints.length,
                pending: open,
                resolved: resolved,
              ),
              const SizedBox(height: 6),
              if (complaints.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: Text(tx('You have not registered any complaints.')),
                  ),
                ),
              for (final c in complaints)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.fill(Colors.white),
                    borderRadius: BorderRadius.circular(18),
                    border: Border(
                      left: BorderSide(
                        color: AppTheme.line(statusColor(c.status)),
                        width: 5,
                      ),
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0x0F000000), blurRadius: 8),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            categoryIcon(c.category),
                            color: AppTheme.ink(AppTheme.primary),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              tx(c.category.label),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          StatusChip(
                            tx(c.status.label),
                            color: statusColor(c.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.referenceNumber,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink(AppTheme.dark),
                        ),
                      ),
                      Text(
                        c.locationText,
                        style: const TextStyle(fontSize: 15),
                      ),
                      if (c.createdAt != null)
                        Text(
                          'Registered ${format.format(c.createdAt!)}',
                          style: TextStyle(
                            fontSize: 15,
                            color: AppTheme.ink(AppTheme.muted),
                          ),
                        ),
                      if (c.attachments.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ComplaintAttachments(complaint: c, repository: repo),
                      ],
                      if (c.officialResponse != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.fill(AppTheme.light),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Response: ${c.officialResponse}',
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  final int total;
  final int pending;
  final int resolved;

  const _CountRow({
    required this.total,
    required this.pending,
    required this.resolved,
  });

  @override
  Widget build(BuildContext context) {
    Widget box(String label, int value, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.fill(color.withValues(alpha: 0.08)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.line(color.withValues(alpha: 0.4)),
          ),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink(color),
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 15)),
          ],
        ),
      ),
    );
    return Row(
      children: [
        box(tx('Total'), total, AppTheme.water),
        const SizedBox(width: 8),
        box(tx('Pending'), pending, AppTheme.orange),
        const SizedBox(width: 8),
        box(tx('Resolved'), resolved, AppTheme.green),
      ],
    );
  }
}
