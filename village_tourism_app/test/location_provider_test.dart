import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/providers/location_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'state changes clear the village and persist the latest selection',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final location = LocationProvider(preferences);
      addTearDown(location.dispose);

      location.selectVillage(pipiliVillage.id);
      location.selectState(jharkhandState.id);
      expect(location.village, isNull);
      location.selectVillage(malutiVillage.id);
      await pumpEventQueue();

      final restored = LocationProvider(preferences);
      addTearDown(restored.dispose);
      expect(restored.state.id, jharkhandState.id);
      expect(restored.village?.id, malutiVillage.id);
    },
  );

  test('invalid selections cannot mix states and villages', () {
    final location = LocationProvider();
    addTearDown(location.dispose);
    location.selectVillage(pipiliVillage.id);
    expect(() => location.selectVillage(malutiVillage.id), throwsArgumentError);
    expect(() => location.selectState('missing'), throwsArgumentError);
    expect(location.state.id, odishaState.id);
    expect(location.village?.id, pipiliVillage.id);
  });

  for (final saved in [
    'invalid json',
    '[]',
    jsonEncode({'stateId': 'removed-state', 'villageId': malutiVillage.id}),
    jsonEncode({'stateId': odishaState.id, 'villageId': malutiVillage.id}),
    jsonEncode({'stateId': odishaState.id, 'villageId': 'removed-village'}),
  ]) {
    test(
      'unavailable or corrupt saved locations fall back safely: $saved',
      () async {
        SharedPreferences.setMockInitialValues({
          LocationProvider.preferenceKey: saved,
        });
        final preferences = await SharedPreferences.getInstance();
        final location = LocationProvider(preferences);
        addTearDown(location.dispose);
        expect(location.state.id, odishaState.id);
        expect(location.village, isNull);
      },
    );
  }
}
