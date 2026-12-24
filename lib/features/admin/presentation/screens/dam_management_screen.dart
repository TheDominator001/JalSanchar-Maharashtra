import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

import '../../../../core/l10n/strings.dart';

import '../../../../core/services/maharashtra_location_service.dart';

import '../../data/models/official_account_model.dart';
import '../../data/models/managed_dam_model.dart';
import '../../data/repositories/managed_dam_repository.dart';
import '../../data/services/dam_import_service.dart';

import 'dam_form_screen.dart';

class DamManagementScreen extends StatefulWidget {
  final OfficialAccountModel account;

  const DamManagementScreen({super.key, required this.account});

  @override
  State<DamManagementScreen> createState() => _DamManagementScreenState();
}

class _DamManagementScreenState extends State<DamManagementScreen> {
  final ManagedDamRepository _repository = ManagedDamRepository();

  final DamImportService _importService = DamImportService();

  final TextEditingController _searchController = TextEditingController();

  List<MaharashtraLocation> _districts = [];

  bool _isLoadingDistricts = true;
  bool _isImporting = false;

  String? _districtError;
  String? _selectedDistrict;

  @override
  void initState() {
    super.initState();
    _loadDistricts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDistricts() async {
    setState(() {
      _isLoadingDistricts = true;
      _districtError = null;
    });

    try {
      final result = await MaharashtraLocationService.getDistricts();

      result.sort((a, b) => a.nameEnglish.compareTo(b.nameEnglish));

      if (!mounted) return;

      setState(() {
        _districts = result;
        _isLoadingDistricts = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _districtError = error.toString();
        _isLoadingDistricts = false;
      });
    }
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tx('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Future<void> _setPublication(
    ManagedDamModel dam, {
    required bool publish,
  }) async {
    final ok = await _confirm(
      publish ? tx('Verify and publish dam?') : tx('Unpublish dam?'),
      publish
          ? 'Confirm that the details of "${dam.damName}" have been checked '
                'against an official source. Citizens will then see this '
                'record.'
          : 'Citizens will no longer see the Firestore record for '
                '"${dam.damName}".',
      publish ? tx('Publish') : tx('Unpublish'),
    );
    if (!ok || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _repository.setPublication(
        damId: dam.damId,
        publish: publish,
        uid: widget.account.uid,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            publish ? tx('Dam published.') : tx('Dam unpublished.'),
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Action failed: $error')));
    }
  }

  Future<void> _deleteDam(ManagedDamModel dam) async {
    final ok = await _confirm(
      'Delete dam record?',
      '"${dam.damName}" (${dam.damId}) will be permanently deleted from '
          'Firestore. Its measurements are not deleted.',
      'Delete',
    );
    if (!ok || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _repository.deleteDam(dam.damId);
      messenger.showSnackBar(SnackBar(content: Text(tx('Dam deleted.'))));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Delete failed: $error')));
    }
  }

  Future<void> _openDamForm({ManagedDamModel? dam}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            DamFormScreen(account: widget.account, existingDam: dam),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tx('Dam list updated successfully.'))),
      );
    }
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _selectedDistrict = null;
    });
  }

  Future<void> _importDamDatabase() async {
    if (!widget.account.isActive || !widget.account.isPersonalAdministrator) {
      return;
    }

    if (_isImporting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(tx('Import Dam Database')),
          content: Text(
            tx(
              'This will import the Maharashtra dam database '
              'from the local JSON asset into Firestore.\n\n'
              'Existing dam IDs will be skipped.\n\n'
              'New records will remain pending verification '
              'and unpublished.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tx('Cancel')),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.cloud_upload),
              label: Text(tx('Start Import')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isImporting = true;
    });

    try {
      final result = await _importService.importDamDatabase(
        account: widget.account,
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final unmappedCount = result.unmappedLocations.values.fold<int>(
            0,
            (total, count) => total + count,
          );

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: AppTheme.ink(Colors.green),
                ),
                SizedBox(width: 10),
                Expanded(child: Text(tx('Import Completed'))),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ImportResultRow(
                      label: tx('Total records'),
                      value: result.total,
                    ),
                    _ImportResultRow(
                      label: tx('Successfully imported'),
                      value: result.imported,
                      color: Colors.green,
                    ),
                    _ImportResultRow(
                      label: tx('Already existing'),
                      value: result.skipped,
                    ),
                    _ImportResultRow(
                      label: tx('Invalid records'),
                      value: result.invalid,
                      color: Colors.red,
                    ),
                    _ImportResultRow(
                      label: tx('Unmapped records'),
                      value: unmappedCount,
                      color: unmappedCount > 0 ? Colors.orange : Colors.green,
                    ),

                    if (result.unmappedLocations.isNotEmpty) ...[
                      const Divider(height: 28),
                      Text(
                        tx('Unmapped locations'),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),

                      ...result.unmappedLocations.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text('${entry.key}: ${entry.value} records'),
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    Text(
                      tx(
                        'Imported records have pending verification '
                        'and draft publication status.',
                      ),
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.ink(AppTheme.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(tx('Close')),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dam import failed: $error'),
          backgroundColor: AppTheme.fill(Colors.red),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
      }
    }
  }

  Widget _buildDistrictDropdown() {
    if (_isLoadingDistricts) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text(tx('Loading Maharashtra districts...')),
            ],
          ),
        ),
      );
    }

    if (_districtError != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tx('Unable to load districts.')),
              const SizedBox(height: 8),
              Text(
                _districtError!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              TextButton.icon(
                onPressed: _loadDistricts,
                icon: const Icon(Icons.refresh),
                label: Text(tx('Retry')),
              ),
            ],
          ),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: _selectedDistrict ?? '',
      isExpanded: true,
      decoration: InputDecoration(
        labelText: tx('Filter by district'),
        border: OutlineInputBorder(),
      ),
      items: [
        DropdownMenuItem(value: '', child: Text(tx('All districts'))),
        ..._districts.map(
          (district) => DropdownMenuItem(
            value: district.nameEnglish,
            child: Text(district.nameEnglish),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _selectedDistrict = value == null || value.isEmpty ? null : value;
        });
      },
    );
  }

  Widget _buildStatistics(List<ManagedDamModel> dams) {
    final verified = dams.where((dam) => dam.isVerified).length;

    final published = dams.where((dam) => dam.isPublished).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 650 ? 3 : 1;

        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;

        final metrics = [
          ('Total Dams', dams.length, Icons.water),
          ('Verified', verified, Icons.verified),
          ('Published', published, Icons.public),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: metrics.map((metric) {
            return SizedBox(
              width: width,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(metric.$3),
                      const SizedBox(height: 12),
                      Text(
                        metric.$2.toString(),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(metric.$1),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;

    if (!account.canAccess(AdminSection.dams)) {
      return Scaffold(
        body: Center(
          child: Text(tx('You are not authorized to access Dam Management.')),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tx('Dam Management')),
        actions: [
          if (account.isPersonalAdministrator)
            IconButton(
              tooltip: tx('Import Dam Database'),
              onPressed: _isImporting ? null : _importDamDatabase,
              icon: const Icon(Icons.cloud_upload_outlined),
            ),

          IconButton(
            tooltip: tx('Refresh'),
            onPressed: () {
              _clearFilters();
              _loadDistricts();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isImporting ? null : () => _openDamForm(),
        icon: const Icon(Icons.add),
        label: Text(tx('Add Dam')),
      ),

      body: StreamBuilder<List<ManagedDamModel>>(
        stream: _repository.watchDams(
          scopeIds: account.scopeIds,
          hasGlobalAccess: account.isPersonalAdministrator,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load dam records:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final dams = snapshot.data ?? <ManagedDamModel>[];

          final query = _searchController.text.trim().toLowerCase();

          final filteredDams = dams.where((dam) {
            final matchesSearch =
                dam.damName.toLowerCase().contains(query) ||
                dam.damId.toLowerCase().contains(query) ||
                (dam.district ?? '').toLowerCase().contains(query) ||
                (dam.river ?? '').toLowerCase().contains(query);

            final matchesDistrict =
                _selectedDistrict == null ||
                (dam.district ?? '').trim().toLowerCase() ==
                    _selectedDistrict!.trim().toLowerCase();

            return matchesSearch && matchesDistrict;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            children: [
              Text(
                tx('Maharashtra Dam Directory'),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              Text(
                tx('Manage dam records within your authorized jurisdiction.'),
              ),

              const SizedBox(height: 20),

              if (_isImporting)
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            tx('Importing dam records into Firestore...'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              _buildStatistics(dams),

              const SizedBox(height: 24),

              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: tx('Search dam name, ID, district or river'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.clear),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              _buildDistrictDropdown(),

              const SizedBox(height: 20),

              Text(
                'Dam Records (${filteredDams.length})',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              if (filteredDams.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        const Icon(Icons.water_drop_outlined, size: 44),
                        const SizedBox(height: 12),
                        Text(tx('No dam records found')),
                        const SizedBox(height: 6),
                        Text(
                          dams.isEmpty
                              ? tx(
                                  'No managed dam records are available in Firestore for this account scope yet.',
                                )
                              : 'Try changing your search or district filter.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...filteredDams.map(
                  (dam) => _DamCard(
                    dam: dam,
                    onEdit: () => _openDamForm(dam: dam),
                    onPublish: account.isPersonalAdministrator
                        ? () => _setPublication(dam, publish: !dam.isPublished)
                        : null,
                    onDelete: account.isPersonalAdministrator
                        ? () => _deleteDam(dam)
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

class _ImportResultRow extends StatelessWidget {
  final String label;
  final int value;
  final Color? color;

  const _ImportResultRow({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value.toString(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color == null ? null : AppTheme.ink(color!),
            ),
          ),
        ],
      ),
    );
  }
}

class _DamCard extends StatelessWidget {
  final ManagedDamModel dam;
  final VoidCallback onEdit;
  final VoidCallback? onPublish;
  final VoidCallback? onDelete;

  const _DamCard({
    required this.dam,
    required this.onEdit,
    this.onPublish,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.water)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    dam.damName,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: tx('Edit dam'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                if (onPublish != null || onDelete != null)
                  PopupMenuButton<String>(
                    tooltip: tx('Dam actions'),
                    onSelected: (value) {
                      if (value == 'publish') onPublish?.call();
                      if (value == 'delete') onDelete?.call();
                    },
                    itemBuilder: (context) => [
                      if (onPublish != null)
                        PopupMenuItem(
                          value: 'publish',
                          child: Text(
                            dam.isPublished
                                ? tx('Unpublish')
                                : 'Verify and publish',
                          ),
                        ),
                      if (onDelete != null)
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(tx('Delete')),
                        ),
                    ],
                  ),
              ],
            ),

            const SizedBox(height: 12),

            Text('Dam ID: ${dam.damId}'),
            Text('District: ${dam.district ?? "Not specified"}'),
            Text('Taluka: ${dam.taluka ?? "Not specified"}'),
            Text('River: ${dam.river ?? "Not specified"}'),

            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              children: [
                Chip(
                  label: Text(dam.verificationStatus),
                  avatar: Icon(
                    dam.isVerified ? Icons.verified : Icons.pending,
                    size: 16,
                  ),
                ),
                Chip(
                  label: Text(dam.publicationStatus),
                  avatar: const Icon(Icons.public, size: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
