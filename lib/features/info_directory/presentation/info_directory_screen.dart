import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/strings.dart';

import '../../citizen/presentation/citizen_sign_in.dart';
import '../data/info_entry.dart';

/// Citizens' view of government schemes (module 35) or help contacts
/// (module 36) for Maharashtra and their saved district.
class InfoDirectoryScreen extends StatefulWidget {
  final InfoKind kind;

  const InfoDirectoryScreen({super.key, required this.kind});

  @override
  State<InfoDirectoryScreen> createState() => _InfoDirectoryScreenState();
}

class _InfoDirectoryScreenState extends State<InfoDirectoryScreen> {
  final _repository = InfoDirectoryRepository();
  Stream<List<InfoEntry>>? _stream;
  String? _district;

  @override
  void initState() {
    super.initState();
    CitizenArea.load().then((area) {
      if (!mounted) return;
      setState(() {
        _district = area.district;
        _stream = _repository.watchPublished(widget.kind, area.district);
      });
    });
  }

  Future<void> _open(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tx('No app on this phone can open that.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isScheme = widget.kind == InfoKind.scheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isScheme ? tx('Government Schemes') : tx('Help and Contacts'),
        ),
      ),
      body: _stream == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<InfoEntry>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(tx('Unable to load. Check your connection.')),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final entries = snapshot.data!;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      _district == null
                          ? tx(
                              'Showing Maharashtra-wide entries. Save your area '
                              'in My Area to also see your district.',
                            )
                          : 'Maharashtra-wide and $_district district.',
                    ),
                    const SizedBox(height: 12),
                    if (entries.isEmpty)
                      Text(
                        isScheme
                            ? tx(
                                'No scheme information has been published yet.',
                              )
                            : 'No help contacts have been published yet.',
                      ),
                    for (final e in entries) _card(e),
                  ],
                );
              },
            ),
    );
  }

  Widget _card(InfoEntry e) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              e.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              e.scopeId == statewideScope
                  ? tx('Maharashtra')
                  : '${e.scopeId} district',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Text(e.description),
            if (e.eligibility != null) ...[
              const SizedBox(height: 6),
              Text('Eligibility: ${e.eligibility}'),
            ],
            const SizedBox(height: 6),
            Text(
              'Source: ${e.officialSource}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Wrap(
              spacing: 8,
              children: [
                if (e.phone != null)
                  TextButton.icon(
                    onPressed: () => _open(Uri(scheme: 'tel', path: e.phone)),
                    icon: const Icon(Icons.call),
                    label: Text(e.phone!),
                  ),
                if (e.email != null)
                  TextButton.icon(
                    onPressed: () =>
                        _open(Uri(scheme: 'mailto', path: e.email)),
                    icon: const Icon(Icons.email_outlined),
                    label: Text(e.email!),
                  ),
                if (e.website != null)
                  TextButton.icon(
                    onPressed: () => _open(Uri.parse(e.website!)),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(tx('Official website')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
