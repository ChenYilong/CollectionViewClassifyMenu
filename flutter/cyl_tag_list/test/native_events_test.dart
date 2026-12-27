import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The delegate events of the native list that the widget forwards: long press, delete and expand / collapse
/// (`CYLMenuDelegate.menu(_:didLongPressItemAt:)`, `menu(_:didDeleteItemAt:)`, `menu(_:didChangeExpanded:inSection:)`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late int viewId;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    viewId = -1;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') {
        viewId = (call.arguments as Map)['id'] as int;
        return 0;
      }
      return null;
    });
  });

  /// What the native side sends: a method call on the view's channel.
  Future<void> fromNative(String method, Object? arguments) async {
    const codec = StandardMethodCodec();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage('com.cyl.cyl_tag_list/view/$viewId', codec.encodeMethodCall(MethodCall(method, arguments)), (_) {});
  }

  Future<void> pump(WidgetTester tester, CylTagListView list) async {
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: Center(child: SizedBox(width: 300, height: 300, child: list))));
    await tester.pump();
  }

  testWidgets('a long press reaches onLongPress with the tag', (tester) async {
    CylTagTap? pressed;
    await pump(tester, CylTagListView(configuration: const {}, onLongPress: (tap) => pressed = tap));
    await fromNative('onLongPress', {'section': 1, 'item': 2, 'title': 'Tea'});
    expect(pressed?.section, 1);
    expect(pressed?.item, 2);
    expect(pressed?.title, 'Tea');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a deleted tag reaches onTagDeleted with its position', (tester) async {
    CylTagPosition? deleted;
    await pump(tester, CylTagListView(configuration: const {}, onTagDeleted: (position) => deleted = position));
    await fromNative('onDelete', {'section': 0, 'item': 3});
    expect(deleted?.section, 0);
    expect(deleted?.item, 3);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a section that expands or collapses reaches onExpandedChanged', (tester) async {
    final changes = <CylSectionExpansion>[];
    await pump(tester, CylTagListView(configuration: const {}, onExpandedChanged: changes.add));
    await fromNative('onExpandedChanged', {'section': 2, 'expanded': true});
    await fromNative('onExpandedChanged', {'section': 2, 'expanded': false});
    expect(changes.map((change) => [change.section, change.expanded]), [[2, true], [2, false]]);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('bottomOverlayInset is never null in the creation parameters: 0 when unset', (tester) async {
    final sent = <Object?>[];
    // The builder is used only on a platform the widget does not know.
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    // finally, not addTearDown: the binding checks the debug variables before tear-downs run.
    try {
      CylTagListView.platformViewBuilder = (viewType, creationParams, onCreated) {
        sent.add(creationParams['bottomOverlayInset']);
        return const SizedBox();
      };
      addTearDown(() => CylTagListView.platformViewBuilder = null);
      await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: CylTagListView(configuration: {})));
      expect(sent, isNotEmpty);
      expect(sent.first, 0);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
