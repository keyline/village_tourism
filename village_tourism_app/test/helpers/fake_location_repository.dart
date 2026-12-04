import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/location_repository.dart';
import 'package:setu/models/tourism_state.dart';
import 'package:setu/models/village.dart';

class FakeLocationRepository extends LocationRepository {
  FakeLocationRepository({
    this.states = tourismStates,
    this.villages = tourismVillages,
  });

  List<TourismState> states;
  List<Village> villages;
  Future<List<TourismState>> Function()? statesLoader;
  Future<List<Village>> Function(TourismState)? villagesLoader;

  @override
  Future<List<TourismState>> fetchStates() async =>
      statesLoader == null ? states : await statesLoader!();

  @override
  Future<List<Village>> fetchVillages(TourismState state) async =>
      villagesLoader == null
      ? villages.where((item) => item.state.id == state.id).toList()
      : await villagesLoader!(state);
}
