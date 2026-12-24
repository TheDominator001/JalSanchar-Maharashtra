import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';

import '../../../core/l10n/strings.dart';

import '../../../core/scope/district_scope.dart';
import '../../citizen/presentation/citizen_sign_in.dart';
import '../../../shared/services/selected_area_storage.dart';

/// Citizens share a rural water supply project video link (module 34) or
/// rate the app (module 33). Both are reviewed by officials.
class CitizenSubmissionsScreen extends StatelessWidget {
  const CitizenSubmissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tx('Share and Feedback')),
          bottom: TabBar(
            tabs: [
              Tab(text: tx('Project video')),
              Tab(text: tx('Rate the app')),
            ],
          ),
        ),
        body: CitizenAuthGate(
          purpose: 'share a video or feedback',
          builder: (context, user) => TabBarView(
            children: [
              _VideoForm(user: user),
              _FeedbackForm(user: user),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoForm extends StatefulWidget {
  final User user;

  const _VideoForm({required this.user});

  @override
  State<_VideoForm> createState() => _VideoFormState();
}

class _VideoFormState extends State<_VideoForm> {
  final _formKey = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _taluka = TextEditingController();
  final _village = TextEditingController();
  final _colony = TextEditingController();
  final _remarks = TextEditingController();
  String? _district;
  bool _saving = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    SelectedAreaStorage.getSavedArea().then((saved) {
      if (!mounted) return;
      setState(() {
        _district = DistrictScope.fromName(saved['districtName']);
        _taluka.text = saved['talukaName'] ?? '';
        _village.text = saved['villageName'] ?? '';
      });
    });
  }

  @override
  void dispose() {
    for (final c in [_url, _taluka, _village, _colony, _remarks]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _status = 'Uploading details…';
    });
    try {
      await FirebaseFirestore.instance.collection('video_submissions').add({
        'submittedBy': widget.user.uid,
        'videoUrl': _url.text.trim(),
        'scopeId': _district,
        'taluka': _taluka.text.trim(),
        'village': _village.text.trim(),
        'colony': _colony.text.trim().isEmpty ? null : _colony.text.trim(),
        'remarks': _remarks.text.trim().isEmpty ? null : _remarks.text.trim(),
        'reviewStatus': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedBy': widget.user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _url.clear();
      _remarks.clear();
      setState(() => _status = 'Submitted. Officials will review the video.');
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'Upload failed. Check the details.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tx(
              'Share a link to a video of a rural water supply project '
              '(for example on YouTube or Google Drive).',
            ),
          ),
          const SizedBox(height: 12),
          _field(_url, tx('Video link (https://…)'), min: 12, url: true),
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
          _field(_taluka, tx('Taluka'), min: 2),
          _field(_village, tx('Village'), min: 2),
          _field(_colony, tx('Colony (optional)'), min: 0),
          _field(_remarks, tx('Remarks (optional)'), min: 0),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Upload status: $_status'),
            ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(tx('Submit video')),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    required int min,
    bool url = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: url ? TextInputType.url : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          final value = v?.trim() ?? '';
          if (value.length < min) return 'Required.';
          if (url && !value.startsWith('https://')) {
            return 'The link must start with https://';
          }
          return null;
        },
      ),
    );
  }
}

class _FeedbackForm extends StatefulWidget {
  final User user;

  const _FeedbackForm({required this.user});

  @override
  State<_FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<_FeedbackForm> {
  int _rating = 0;
  final _reason = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0 || _reason.text.trim().length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tx('Choose a star rating and tell us the main reason.'),
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('feedback').add({
        'userId': widget.user.uid,
        'rating': _rating,
        'reason': _reason.text.trim(),
        'reviewStatus': 'new',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedBy': widget.user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _reason.clear();
      setState(() => _rating = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tx('Thank you for your feedback.')),
          backgroundColor: AppTheme.fill(Colors.green),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tx('Could not send feedback.'))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(tx('How would you rate Jal Sanchar?')),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i star${i == 1 ? '' : 's'}',
                icon: Icon(
                  i <= _rating ? Icons.star : Icons.star_border,
                  color: AppTheme.ink(Colors.amber),
                  size: 36,
                ),
                onPressed: () => setState(() => _rating = i),
              ),
          ],
        ),
        TextField(
          controller: _reason,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: InputDecoration(
            labelText: tx('Main reason for your rating'),
            border: OutlineInputBorder(),
          ),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(tx('Send feedback')),
        ),
      ],
    );
  }
}
