// UNVERIFIED: written statically on Linux, never compiled or run. Run it on a HarmonyOS emulator (`flutter test
// integration_test/ohos_events_test.dart -d <ohos device>`); a platform view may need tuned gesture positions.
import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a long press reaches Dart from the native list', (tester) async {
    final longPresses = <CylTagTap>[];
    final controller = CylTagListController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CylTagListView(
          controller: controller,
          configuration: {
            'longPressAction': 'report',
            'sections': [
              {
                'title': 'events',
                'items': [for (var i = 0; i < 12; i++) {'title': 'tag $i', 'deletable': true}],
              },
            ],
          },
          onLongPress: longPresses.add,
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.isAttached, isTrue);

    // The first tag sits at the list's top left: press it for a second.
    final origin = tester.getTopLeft(find.byType(CylTagListView)) + const Offset(40, 24);
    await tester.longPressAt(origin);
    await tester.pump(const Duration(milliseconds: 500));
    expect(longPresses, isNotEmpty, reason: 'onLongPress from the core\'s menuDidLongPressItem');
    expect(longPresses.first.title, 'tag 0');

  });

  // UNVERIFIED: the fold control is native, so the Flutter finders cannot see it. With 4 tags a row and 1 visible row it
  // takes the last slot of the first row (docs/tag-section-style.md "tail fold control"); adjust the offset on a device.
  testWidgets('expanding a folded section reaches onExpandedChanged', (tester) async {
    final expansions = <CylSectionExpansion>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CylTagListView(
          configuration: {
            'itemsPerRow': 4,
            'defaultVisibleRows': 1,
            'sections': [
              {
                'items': [for (var i = 0; i < 12; i++) {'title': 'tag $i'}],
              },
            ],
          },
          onExpandedChanged: expansions.add,
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));

    final corner = tester.getTopRight(find.byType(CylTagListView));
    await tester.tapAt(corner + const Offset(-40, 24));
    await tester.pump(const Duration(milliseconds: 500));
    expect(expansions, isNotEmpty, reason: 'onExpandedChanged from the core\'s menuDidChangeExpanded');
    expect(expansions.first.section, 0);
    expect(expansions.first.expanded, isTrue);
  });
}
