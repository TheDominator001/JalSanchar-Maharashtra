
import '../models/dam_model.dart';
import '../repositories/dam_repository.dart';
import 'dam_distance_service.dart';

class NearbyDamsService {
  final DamRepository _damRepository;

  NearbyDamsService({DamRepository? damRepository})
      : _damRepository = damRepository ?? DamRepository();

  Future<List<DamModel>> getAllDams() {
    return _damRepository.getAllDams();
  }

  Future<List<DamModel>> searchDams(String query) {
    return _damRepository.searchDams(query);
  }

  Future<List<DamDistanceResult>> getNearbyDams({
    required double userLatitude,
    required double userLongitude,
  }) async {
    final dams = await _damRepository.getDamsWithCoordinates();

    return DamDistanceService.sortByDistance(
      userLatitude: userLatitude,
      userLongitude: userLongitude,
      dams: dams,
    );
  }
}
