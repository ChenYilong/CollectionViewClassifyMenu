// UNVERIFIED: written statically on Linux, never compiled or run. Run it on a HarmonyOS emulator (`flutter test
// integration_test/ohos_events_test.dart -d <ohos device>`); a platform view may need tuned gesture positions.
import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('long press and expand reach Dart from the native list', (tester) async {
    final longPresses = <CylTagTap>[];
    final expansions = <CylSectionExpansion>[];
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
          onExpandedChanged: expansions.add,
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

    // Expand/fold: needs a section taller than its default visible rows; the fold control is the list's last tag.
    // TODO(device): locate it with the accessibility label and assert `expansions.single.expanded` once the example exposes it;
    // until then `onExpandedChanged` is pinned by `test/ohos_events_contract_test.dart` (source) and the core's host test.
  });
}
