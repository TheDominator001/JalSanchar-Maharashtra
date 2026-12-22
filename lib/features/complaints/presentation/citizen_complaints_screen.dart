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
  ComplaintStatus.inProgress => AppTheme.primaryBlue,
  ComplaintStatus.resolved => AppTheme.green,
  ComplaintStatus.rejected => AppTheme.red,
  ComplaintStatus.closed => Colors.blueGrey,
};

/// Citizens register water complaints by filling a form or by recording
/// their voice, add photos and videos, and track official responses
/// (module 18). They are not asked for their name or mobile number.
class CitizenComplaintsScreen extends StatelessWidget {
  const CitizenComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CitizenAuthGate(
        purpose: 'register and track complaints',
        builder: (context, user) => ComplaintFlow(uid: user.uid),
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
      _snack('Record your complaint before going to the next step.');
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
      final XFile? picked = kind == MediaKind.photo
          ? await _picker.pickImage(
              source: source,
              imageQuality: 70,
              maxWidth: 1920,
            )
          : await _picker.pickVideo(
              source: source,
              maxDuration: const Duration(seconds: 60),
            );
      if (picked == null) return;
      final file = File(picked.path);
      final size = await file.length();
      if (size > kind.maxBytes) {
        _snack(
          '${kind.label} is too large. The limit is '
          '${formatBytes(kind.maxBytes)}.',
        );
        return;
      }
      setState(() => _media.add(PendingMedia(kind, file, size)));
    } catch (_) {
      _snack('Could not open the camera or gallery.');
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
      _snack('Choose your district.');
      return;
    }
    final details = _details.text.trim();
    final description = _mode == _Mode.recording
        ? 'Voice complaint recorded in the app.'
              '${details.isEmpty ? '' : ' $details'}'
        : details;

    setState(() {
      _saving = true;
      _progress = null;
    });
    try {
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
        urbanBodyCode: _urban ? _urbanBody?.code : null,
        wardCode: _urban ? _ward?.code : null,
        media: List.of(_media),
        onProgress: (done, total) {
          if (mounted && total > 0) {
            setState(() => _progress = 'Uploading $done of $total files...');
          }
        },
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
            ? 'Could not submit the complaint. Please try again.'
            : 'Could not upload the files. Check your internet and try '
                  'again.',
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
        icon: const Icon(
          Icons.check_circle_rounded,
          color: AppTheme.green,
          size: 56,
        ),
        title: const Text('Complaint registered'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your reference number is'),
            const SizedBox(height: 6),
            SelectableText(
              reference,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkBlue,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You will get a notification when officials respond.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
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
                    const Text(
                      'Jal Sanchar',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      tr('complaint.title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (AppSettings.language.value == 'en')
                      const Text(
                        'तक्रार नोंदवा',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _openMyComplaints,
                icon: const Icon(Icons.track_changes_rounded, size: 18),
                label: const Text('Track'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'No regular water supply, a damaged pipeline, dirty water or '
                  'any other drinking water problem? Register it here and '
                  'your local water office will respond.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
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
          color: selected ? AppTheme.orange : Colors.white,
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
                  Icon(icon, color: selected ? Colors.white : AppTheme.orange),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: selected ? Colors.white : AppTheme.brown,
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
              color: active ? AppTheme.teal : const Color(0xFFDCE3EC),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? AppTheme.teal : Colors.black45,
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
            _mode == _Mode.form ? 'Details' : 'Voice & place',
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(top: 19),
            height: 3,
            color: _step >= 1 ? AppTheme.teal : const Color(0xFFDCE3EC),
          ),
        ),
        Expanded(child: dot(1, Icons.photo_camera_rounded, 'Photo & Video')),
      ],
    );
  }

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE3EAF3)),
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
          decoration: const BoxDecoration(
            color: AppTheme.teal,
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
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkBlue,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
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
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppTheme.red),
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
        prefixIcon: Icon(icon, color: AppTheme.primaryBlue),
        hintText: items.isEmpty ? 'Choose the one above first' : hint,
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
      validator: (v) => required && v == null ? 'Please choose.' : null,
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
              recording ? 'Record your complaint' : 'Complaint details',
              recording
                  ? 'Say what the problem is and since when. Then choose '
                        'the place.'
                  : 'Fill in the details below correctly to register '
                        'your complaint.',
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
            _label('Type of problem'),
            DropdownButtonFormField<ComplaintCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(
                prefixIcon: Icon(
                  _category == null
                      ? Icons.report_problem_outlined
                      : categoryIcon(_category!),
                  color: AppTheme.primaryBlue,
                ),
                hintText: 'Choose the problem',
              ),
              items: [
                for (final c in ComplaintCategory.values)
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? 'Please choose.' : null,
            ),
            _label('Area type'),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.agriculture_rounded),
                  label: Text('Village'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.location_city_rounded),
                  label: Text('City / Town'),
                ),
              ],
              selected: {_urban},
              onSelectionChanged: (v) => setState(() => _urban = v.first),
            ),
            _label('District'),
            _locationDropdown(
              icon: Icons.map_outlined,
              hint: 'Choose district',
              items: _districts,
              value: _district,
              onChanged: _selectDistrict,
            ),
            if (!_urban) ...[
              _label('Taluka'),
              _locationDropdown(
                icon: Icons.account_tree_outlined,
                hint: 'Choose taluka',
                items: _talukas,
                value: _taluka,
                onChanged: _selectTaluka,
              ),
              _label('Village'),
              _locationDropdown(
                icon: Icons.home_work_outlined,
                hint: 'Choose village',
                items: _villages,
                value: _village,
                onChanged: (v) => setState(() => _village = v),
              ),
            ] else ...[
              _label('City or town'),
              _locationDropdown(
                icon: Icons.location_city_outlined,
                hint: 'Choose municipal body',
                items: _urbanBodies,
                value: _urbanBody,
                onChanged: _selectUrbanBody,
              ),
              _label('Ward', required: false),
              _locationDropdown(
                icon: Icons.grid_view_rounded,
                hint: 'Choose ward',
                items: _wards,
                value: _ward,
                required: false,
                onChanged: (v) => setState(() => _ward = v),
              ),
            ],
            _label('Address or nearby landmark'),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(
                prefixIcon: Icon(
                  Icons.place_outlined,
                  color: AppTheme.primaryBlue,
                ),
                hintText: 'Lane, locality or nearby place',
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Enter the place of the problem.'
                  : null,
            ),
            _label(
              recording ? 'Anything to add in writing' : 'Describe the problem',
              required: !recording,
            ),
            TextFormField(
              controller: _details,
              minLines: 3,
              maxLines: 6,
              maxLength: 1500,
              decoration: InputDecoration(
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(Icons.notes_rounded, color: AppTheme.primaryBlue),
                ),
                hintText: recording
                    ? 'Optional'
                    : 'What is the problem and since when?',
              ),
              validator: (v) =>
                  !recording && (v == null || v.trim().length < 10)
                  ? 'Write at least 10 characters.'
                  : null,
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: _next,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Next: Photo & Video'),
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
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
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
            'Photo, video and voice',
            'Optional. Up to ${ComplaintRepository.maxAttachments} files. '
                'Only you and the officials handling your complaint can '
                'see them.',
          ),
          Row(
            children: [
              pick(
                Icons.photo_camera_rounded,
                'Take\nphoto',
                AppTheme.primaryBlue,
                () => _addMedia(MediaKind.photo, ImageSource.camera),
              ),
              const SizedBox(width: 8),
              pick(
                Icons.photo_library_rounded,
                'Photo from\ngallery',
                AppTheme.teal,
                () => _addMedia(MediaKind.photo, ImageSource.gallery),
              ),
              const SizedBox(width: 8),
              pick(
                Icons.videocam_rounded,
                'Record\nvideo',
                AppTheme.purple,
                () => _addMedia(MediaKind.video, ImageSource.camera),
              ),
              const SizedBox(width: 8),
              pick(
                Icons.video_library_rounded,
                'Video from\ngallery',
                AppTheme.pink,
                () => _addMedia(MediaKind.video, ImageSource.gallery),
              ),
            ],
          ),
          if (_mode == _Mode.form) ...[
            const SizedBox(height: 14),
            const Text(
              'Voice note (optional)',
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
                style: const TextStyle(color: AppTheme.primaryBlue),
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
                child: const Text('Back'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.green,
                  ),
                  onPressed: _saving ? null : _submit,
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Submit complaint'),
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
              color: Colors.white.withValues(alpha: 0.16),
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
              decoration: const BoxDecoration(
                color: AppTheme.orange,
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
      appBar: AppBar(title: const Text('My Complaints')),
      body: StreamBuilder<List<Complaint>>(
        stream: repo.watchMine(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load your complaints.'));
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
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: Text('You have not registered any complaints.'),
                  ),
                ),
              for (final c in complaints)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border(
                      left: BorderSide(color: statusColor(c.status), width: 5),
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
                            color: AppTheme.primaryBlue,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              c.category.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          StatusChip(
                            c.status.label,
                            color: statusColor(c.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.referenceNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkBlue,
                        ),
                      ),
                      Text(
                        c.locationText,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      if (c.createdAt != null)
                        Text(
                          'Registered ${format.format(c.createdAt!)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Colors.black45,
                          ),
                        ),
                      if (c.attachments.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ComplaintAttachments(
                          attachments: c.attachments,
                          repository: repo,
                        ),
                      ],
                      if (c.officialResponse != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.lightBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Response: ${c.officialResponse}',
                            style: const TextStyle(fontSize: 12.5),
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
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
    return Row(
      children: [
        box('Total', total, AppTheme.primaryBlue),
        const SizedBox(width: 8),
        box('Pending', pending, AppTheme.orange),
        const SizedBox(width: 8),
        box('Resolved', resolved, AppTheme.green),
      ],
    );
  }
}
