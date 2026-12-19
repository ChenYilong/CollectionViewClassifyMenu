import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A source contract, not a behaviour test (nothing runs the ArkTS code here): every method the widget answers from the
/// native side (`call.method == 'onXxx'`) must be sent by the HarmonyOS plugin too, as the Android plugin does. A new event
/// added to the widget without the ArkTS side fails here, which is how the long press, delete and expand events were missed.
void main() {
  final widget = File('lib/cyl_collection_view_classify_menu.dart').readAsStringSync();
  final ohos = File('../cyl_tag_list_ohos/ohos/src/main/ets/components/plugin/CylTagListOhosPlugin.ets').readAsStringSync();

  test('the plugin sends every event the widget handles', () {
    final events = RegExp(r"call\.method == '(on\w+)'").allMatches(widget).map((m) => m.group(1)!).toSet();
    expect(events, containsAll(<String>['onTap', 'onSelectionChanged', 'onLongPress', 'onDelete', 'onExpandedChanged']));
    for (final event in events) {
      expect(ohos.contains("invokeMethod('$event'"), isTrue, reason: 'CylTagListOhosPlugin.ets never sends $event');
    }
  });

  test('the payload keys of the three delegate events are the Android plugin\'s', () {
    expect(RegExp(r"set\('section'.*\n.*set\('item'.*\n.*set\('title'.*\n.*invokeMethod\('onLongPress'").hasMatch(ohos), isTrue);
    expect(RegExp(r"set\('section'.*\n.*set\('item'.*\n.*invokeMethod\('onDelete'").hasMatch(ohos), isTrue);
    expect(RegExp(r"set\('section'.*\n.*set\('expanded'.*\n.*invokeMethod\('onExpandedChanged'").hasMatch(ohos), isTrue);
  });
}
