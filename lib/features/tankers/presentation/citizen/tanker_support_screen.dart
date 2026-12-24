import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/scope/district_scope.dart';
import '../../../citizen/presentation/citizen_sign_in.dart';
import '../../data/models/tanker_models.dart';
import '../../data/repositories/tanker_repository.dart';
import 'operator_application_screen.dart';

/// Citizen tanker support: approved tanker sellers in the chosen district,
/// with their contact number so the citizen can call, text or WhatsApp
/// them directly. Only government operators and private operators
/// approved by the local administration are listed (enforced by the
/// Firestore rules).
class TankerSupportScreen extends StatefulWidget {
  const TankerSupportScreen({super.key});

  @override
  State<TankerSupportScreen> createState() => _TankerSupportScreenState();
}

class _TankerSupportScreenState extends State<TankerSupportScreen> {
  final _repository = TankerRepository();
  bool _loadingArea = true;
  String? _district;
  String _search = '';
  Stream<List<TankerOperator>>? _stream;

  @override
  void initState() {
    super.initState();
    CitizenArea.load().then((area) {
      if (!mounted) return;
      setState(() {
        _loadingArea = false;
        _setDistrict(area.district);
      });
    });
  }

  void _setDistrict(String? district) {
    _district = district;
    _stream = district == null
        ? null
        : _repository.watchVerifiedOperators(district);
  }

  Future<void> _open(Uri uri) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tx('No app on this phone can open that.'))),
      );
    }
  }

  bool _matches(TankerOperator o) {
    if (_search.isEmpty) return true;
    final text = [
      o.name,
      o.organisation ?? '',
      ...o.serviceAreas,
    ].join(' ').toLowerCase();
    return text.contains(_search);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('Tanker Support'))),
      body: _loadingArea
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                  onChanged: (v) => setState(() => _setDistrict(v)),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: tx('Search by name, taluka, village or ward'),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _search = v.trim().toLowerCase()),
                ),
                const SizedBox(height: 12),
                Text(
                  tx(
                    'These tanker operators are approved by your local '
                    'administration. Contact them directly to arrange water '
                    'and agree the price and time.',
                  ),
                ),
                const SizedBox(height: 12),
                if (_stream == null)
                  Text(tx('Choose your district to see approved sellers.'))
                else
                  StreamBuilder<List<TankerOperator>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Text(
                          tx(
                            'Unable to load tanker sellers. Check your '
                            'connection.',
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final operators = snapshot.data!.where(_matches).toList()
                        ..sort((a, b) {
                          // Government operators first.
                          if (a.type != b.type) {
                            return a.type == OperatorType.government ? -1 : 1;
                          }
                          return a.name.compareTo(b.name);
                        });
                      if (operators.isEmpty) {
                        return Text(
                          _search.isEmpty
                              ? 'No approved tanker sellers are listed for '
                                    '$_district yet.'
                              : 'No approved sellers match your search.',
                        );
                      }
                      return Column(
                        children: operators.map(_sellerCard).toList(),
                      );
                    },
                  ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  icon: const Icon(Icons.app_registration),
                  label: Text(tx('Sell water? Register as a tanker operator')),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OperatorApplicationScreen(),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sellerCard(TankerOperator o) {
    final phone = o.contactPhone;
    final digits = phone.replaceAll('+', '');
    final isGovernment = o.type == OperatorType.government;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isGovernment ? Icons.account_balance : Icons.storefront),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    o.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    isGovernment ? tx('Government') : tx('Approved private'),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (o.organisation != null && o.organisation!.isNotEmpty)
              Text(o.organisation!),
            if (o.serviceAreas.isNotEmpty)
              Text('Serves: ${o.serviceAreas.join(', ')}'),
            const SizedBox(height: 4),
            SelectableText(
              phone,
              style: const TextStyle(fontSize: 18, letterSpacing: 0.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  onPressed: () => _open(Uri(scheme: 'tel', path: phone)),
                  icon: const Icon(Icons.call),
                  label: Text(tx('Call')),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(
                    Uri.parse(
                      'https://wa.me/$digits?text=${Uri.encodeComponent('Hello, I found you on Jal Sanchar and need tanker water.')}',
                    ),
                  ),
                  icon: const Icon(Icons.chat),
                  label: Text(tx('WhatsApp')),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(Uri(scheme: 'sms', path: phone)),
                  icon: const Icon(Icons.sms_outlined),
                  label: Text(tx('SMS')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
