
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/services/gps_location_service.dart';
import '../data/models/dam_model.dart';
import '../data/services/nearby_dams_service.dart';
import '../data/services/dam_distance_service.dart';

class NearbyDamsScreen extends StatefulWidget {
  const NearbyDamsScreen({super.key});

  @override
  State<NearbyDamsScreen> createState() => _NearbyDamsScreenState();
}

class _NearbyDamsScreenState extends State<NearbyDamsScreen> {
  final NearbyDamsService _service = NearbyDamsService();
  final TextEditingController _searchController = TextEditingController();

  List<DamModel> _allDams = [];
  List<DamDistanceResult> _nearbyDams = [];

  Position? _currentPosition;

  bool _loading = true;
  bool _detectingLocation = false;
  bool _showNearby = true;

  String? _errorMessage;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDams();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Load the dam directory.
  Future<void> _loadDams() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }

    try {
      final dams = await _service.getAllDams();

      if (!mounted) return;

      setState(() {
        _allDams = dams;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _loading = false;
      });
    }
  }

  // Detect GPS and calculate nearest dams.
  Future<void> _findNearbyDams() async {
    setState(() {
      _detectingLocation = true;
      _errorMessage = null;
    });

    try {
      final position = await GpsLocationService.getCurrentLocation();

      final dams = await _service.getNearbyDams(
        userLatitude: position.latitude,
        userLongitude: position.longitude,
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _nearbyDams = dams;
        _showNearby = true;
        _detectingLocation = false;
      });

      if (dams.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No dams with valid coordinates are available yet.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _detectingLocation = false;
        _errorMessage = error.toString();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to detect nearby dams: $error'),
        ),
      );
    }
  }

  // Open the selected dam's details.
  void _openDamDetails(DamModel dam) {
    context.push(
      '/dam-details/${Uri.encodeComponent(dam.damId)}',
    );
  }

  // Search dams by name, district or river.
  List<DamModel> get _filteredDams {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return _allDams;

    return _allDams.where((dam) {
      return dam.damName.toLowerCase().contains(query) ||
          (dam.district?.toLowerCase().contains(query) ?? false) ||
          (dam.river?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredDams = _filteredDams;

    final hasResults = _showNearby
        ? _nearbyDams.isNotEmpty
        : filteredDams.isNotEmpty;

    final resultCount = _showNearby
        ? _nearbyDams.length
        : filteredDams.length;

    // Seven fixed positions for the screen header and section heading.
    // Actual dam cards are built lazily by ListView.builder.
    final itemCount = 7 + (hasResults ? resultCount : 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Dams'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadDams,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh dam directory',
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _errorMessage != null && _allDams.isEmpty
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _loadDams,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: itemCount,

                    // Only visible dam cards are built.
                    itemBuilder: (context, index) {
                      switch (index) {
                        case 0:
                          return _buildLocationCard();

                        case 1:
                          return const SizedBox(height: 20);

                        case 2:
                          return _buildSearchField();

                        case 3:
                          return const SizedBox(height: 16);

                        case 4:
                          return _buildSectionSelector();

                        case 5:
                          return const SizedBox(height: 16);

                        case 6:
                          if (!hasResults) {
                            if (_showNearby) {
                              if (_currentPosition == null) {
                                return _buildEmptyState(
                                  Icons.location_searching,
                                  'Location not detected',
                                  'Tap Find Nearby Dams to discover '
                                      'dams around you.',
                                );
                              }

                              return _buildEmptyState(
                                Icons.water_drop_outlined,
                                'No nearby dam records',
                                'The database currently has no dams '
                                    'with valid coordinates.',
                              );
                            }

                            return _buildEmptyState(
                              Icons.search_off,
                              'No dams found',
                              'Try another dam name, district or river.',
                            );
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _showNearby
                                  ? '$resultCount nearby dam records'
                                  : '$resultCount dam records',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          );

                        default:
                          final damIndex = index - 7;

                          if (_showNearby) {
                            return _buildNearbyDamCard(
                              _nearbyDams[damIndex],
                            );
                          }

                          return _buildDirectoryDamCard(
                            filteredDams[damIndex],
                          );
                      }
                    },
                  ),
                ),
    );
  }

  // Location information card.
  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.location_on_rounded),
              SizedBox(width: 8),
              Text(
                'Find dams near you',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _currentPosition == null
                ? 'Detect your location to find the nearest dams.'
                : 'GPS: ${_currentPosition!.latitude.toStringAsFixed(4)}, '
                    '${_currentPosition!.longitude.toStringAsFixed(4)}',
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  _detectingLocation ? null : _findNearbyDams,
              icon: _detectingLocation
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                _detectingLocation
                    ? 'Detecting location...'
                    : 'Find Nearby Dams',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Search field.
  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
          _showNearby = false;
        });
      },
      decoration: InputDecoration(
        hintText: 'Search dam, district or river',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _searchQuery = '';
                  });
                },
                icon: const Icon(Icons.clear),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  // Nearby / All Maharashtra selector.
  Widget _buildSectionSelector() {
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(
          value: true,
          label: Text('Nearby Dams'),
          icon: Icon(Icons.near_me),
        ),
        ButtonSegment(
          value: false,
          label: Text('All Maharashtra'),
          icon: Icon(Icons.water),
        ),
      ],
      selected: {_showNearby},
      onSelectionChanged: (selection) {
        setState(() {
          _showNearby = selection.first;
          _searchQuery = '';
          _searchController.clear();
        });
      },
    );
  }

  // Nearby dam card.
  Widget _buildNearbyDamCard(DamDistanceResult result) {
    final dam = result.dam;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _openDamDetails(dam),
        leading: const CircleAvatar(
          child: Icon(Icons.water_drop),
        ),
        title: Text(
          dam.damName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text([
          if (dam.district?.isNotEmpty == true)
            dam.district!,
          if (dam.river?.isNotEmpty == true)
            'River: ${dam.river}',
          if (dam.category?.isNotEmpty == true)
            dam.category!,
        ].join(' • ')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DamDistanceService.formatDistance(result.distanceKm),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  // All Maharashtra dam card.
  Widget _buildDirectoryDamCard(DamModel dam) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _openDamDetails(dam),
        leading: const CircleAvatar(
          child: Icon(Icons.water_drop_outlined),
        ),
        title: Text(
          dam.damName,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text([
          if (dam.district?.isNotEmpty == true)
            dam.district!,
          if (dam.category?.isNotEmpty == true)
            dam.category!,
        ].join(' • ')),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  // Empty state.
  Widget _buildEmptyState(
    IconData icon,
    String title,
    String message,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            icon,
            size: 52,
            color: Colors.grey,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Error state.
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text('Unable to load dam directory'),
            const SizedBox(height: 8),
            Text(_errorMessage ?? 'Unknown error'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadDams,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
