import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supply_closet/services/doorway_scan.dart';
import 'package:supply_closet/models/supply_item.dart';
import 'package:supply_closet/models/supply_room.dart';
import 'package:supply_closet/models/user_profile.dart';
import 'package:supply_closet/screens/find/doorway_finder_controls.dart';

class _MappedBinStorage extends Fake implements SharedPreferencesAsync {
  @override
  Future<String?> getString(String key) async => key == 'doorway.v1/u/f/floor/r'
      ? '{"version":1,"width":0.88,"bins":{"A:2":[1.25,-0.5,3.0]}}'
      : null;
}

void main() {
  testWidgets(
      'one-tap AR hunt confirms only when the user reports finding the tracked supply',
      (tester) async {
    final scanner = DoorwayScanService(storage: _MappedBinStorage());
    const channel = MethodChannel('app.supplycloset/doorway');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var result = 'cancelled';
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.arguments['point'], [1.25, -0.5, 3.0]);
      expect(call.arguments['claimSupply'], isTrue);
      expect(call.arguments['label'], 'Gloves · Shelf A, Bin 2');
      return {'status': result};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    var confirmed = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: DoorwayFinderControls(
      scanner: scanner,
      featured: true,
      onFound: () => confirmed++,
      room: SupplyRoom.uninitiated('r'),
      profile: UserProfile(
          uid: 'u', displayName: 'Nurse', facilityId: 'f', unitId: 'floor'),
      supply: SupplyItem(
          id: 'gloves',
          name: 'Gloves',
          location: SupplyLocation(shelf: 'A', bin: 2, x: 0, y: 0, z: 0),
          confidence: 1,
          lastConfirmed: DateTime(2026),
          tagCount: 1,
          taggedByUserIds: []),
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start AR hunt'));
    await tester.pumpAndSettle();
    expect(confirmed, 0);
    result = 'found';
    await tester.tap(find.text('Start AR hunt'));
    await tester.pumpAndSettle();
    expect(confirmed, 1);
  });
}
