import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/location_repository.dart';
import 'package:setu/models/tourism_state.dart';
import 'package:setu/models/tourism_district.dart';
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

  Future<List<TourismDistrict>> Function(TourismState)? districtsLoader;

  @override
  Future<List<TourismDistrict>> fetchDistricts(TourismState state) async =>
      districtsLoader != null
      ? districtsLoader!(state)
      : {
          for (final village in villages.where(
            (item) => item.state.id == state.id && item.district.isNotEmpty,
          ))
            village.districtKey: TourismDistrict(
              id: village.districtKey,
              name: village.district,
            ),
        }.values.toList();

  @override
  Future<List<Village>> fetchVillages(TourismState state) async =>
      villagesLoader == null
      ? villages.where((item) => item.state.id == state.id).toList()
      : await villagesLoader!(state);
}
