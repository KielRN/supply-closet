import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supply_closet/config/theme.dart';
import 'package:supply_closet/models/supply_item.dart';
import 'package:supply_closet/models/supply_room.dart';
import 'package:supply_closet/screens/find/doorway_finder_controls.dart';
import 'package:supply_closet/screens/find/supply_finder_list.dart';

void main() {
  final gloves = SupplyItem(
    id: 'gloves',
    name: 'Sterile examination gloves, medium',
    location: SupplyLocation(shelf: 'B', bin: 4, x: 0, y: 0, z: 0),
    confidence: 1,
    lastConfirmed: DateTime(2026),
    tagCount: 1,
    taggedByUserIds: [],
  );

  testWidgets(
      'Finder shows directions at large text size and keeps room tools in the menu',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var setupOpened = false;
    SupplyItem? selected;
    await tester.pumpWidget(MaterialApp(
      theme: SupplyClosetTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(textScaler: const TextScaler.linear(1.8)),
        child: Scaffold(
            body: SupplyFinderList(
          roomName: 'North supply room',
          unitName: 'Med 3A',
          controller: controller,
          supplies: [gloves],
          xp: 225,
          roomView: const SizedBox.expand(),
          huntControls: const Text('Start AR hunt'),
          found: const {},
          loading: false,
          hasError: false,
          onRetry: () {},
          onRoom: () {},
          onSetup: () => setupOpened = true,
          onRequests: () {},
          onTag: () {},
          onHints: () {},
          onPreview: () {},
          onSelect: (item) => selected = item,
        )),
      ),
    ));
    expect(find.text('AR Finder'), findsOneWidget);
    expect(find.text('Room preview'), findsOneWidget);
    expect(find.textContaining('225 XP'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Shelf B, Bin 4'), 280,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shelf B, Bin 4'));
    expect(selected, same(gloves));
    await tester.scrollUntilVisible(find.byTooltip('Room options'), -280,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Room options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Room setup'));
    await tester.pumpAndSettle();
    expect(setupOpened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'supply details keep text directions and found/missing actions available without AR',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: SupplyClosetTheme.lightTheme,
      home: Scaffold(
          body: SupplyDetailsSheet(
        item: gloves,
        room: SupplyRoom.uninitiated('north'),
        profile: null,
        alreadyFound: false,
        onPreview: () {},
      )),
    ));
    expect(find.text(gloves.name), findsOneWidget);
    expect(find.text('Shelf B, Bin 4'), findsOneWidget);
    expect(find.text('Found it'), findsOneWidget);
    expect(find.text('Report missing'), findsOneWidget);
  });
}
