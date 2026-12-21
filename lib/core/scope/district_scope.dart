/// Canonical Maharashtra district names used as Firestore `scopeId` values.
///
/// Dams, water schedules, announcements and official jurisdictions all use
/// the same district-level scope IDs, so a citizen's saved district and an
/// official's jurisdiction match the records they need.
abstract final class DistrictScope {
  /// The 36 districts of Maharashtra, using current official names.
  static const List<String> districts = [
    'Ahilyanagar',
    'Akola',
    'Amravati',
    'Beed',
    'Bhandara',
    'Buldhana',
    'Chandrapur',
    'Chhatrapati Sambhajinagar',
    'Dharashiv',
    'Dhule',
    'Gadchiroli',
    'Gondia',
    'Hingoli',
    'Jalgaon',
    'Jalna',
    'Kolhapur',
    'Latur',
    'Mumbai City',
    'Mumbai Suburban',
    'Nagpur',
    'Nanded',
    'Nandurbar',
    'Nashik',
    'Palghar',
    'Parbhani',
    'Pune',
    'Raigad',
    'Ratnagiri',
    'Sangli',
    'Satara',
    'Sindhudurg',
    'Solapur',
    'Thane',
    'Wardha',
    'Washim',
    'Yavatmal',
  ];

  /// Former names and common spellings returned by location sources.
  static const Map<String, String> _aliases = {
    'ahmednagar': 'Ahilyanagar',
    'ahmadnagar': 'Ahilyanagar',
    'aurangabad': 'Chhatrapati Sambhajinagar',
    'chhatrapati sambhaji nagar': 'Chhatrapati Sambhajinagar',
    'osmanabad': 'Dharashiv',
    'bid': 'Beed',
    'buldana': 'Buldhana',
    'gondiya': 'Gondia',
    'nasik': 'Nashik',
    'amaravati': 'Amravati',
    'amrawati': 'Amravati',
    'amarawati': 'Amravati',
    'raigarh': 'Raigad',
    'mumbai': 'Mumbai City',
    'mumbai city': 'Mumbai City',
    'mumbai suburban': 'Mumbai Suburban',
  };

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Returns the canonical scope ID for a district name, or `null` when the
  /// name is not a recognised Maharashtra district.
  static String? fromName(String? name) {
    if (name == null) return null;

    final normalized = _normalize(name);
    if (normalized.isEmpty) return null;

    for (final district in districts) {
      if (_normalize(district) == normalized) return district;
    }

    return _aliases[normalized];
  }
}
