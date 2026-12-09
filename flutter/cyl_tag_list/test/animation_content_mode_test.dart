import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The display mode of the animated icons (CYLTabBarController's `tabBarItemAnimationViewContentMode()` for tags): the widget
/// sends its `tagItemAnimationViewContentMode()` to the native list when the view is made and whenever it changes; a subclass
/// can override it; null sends null (the native default).
class _FillList extends CylTagListView {
  const _FillList({required super.configuration});

  @override
  CylTagAnimationContentMode? tagItemAnimationViewContentMode() => CylTagAnimationContentMode.aspectFill;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const codec = StandardMessageCodec();
  late List<Map<Object?, Object?>> created;
  late List<MethodCall> listCalls;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    created = [];
    listCalls = [];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') {
        final arguments = call.arguments as Map;
        final params = arguments['params'];
        if (params is Uint8List) created.add(codec.decodeMessage(ByteData.sublistView(params)) as Map<Object?, Object?>);
        // A hybrid composition view is created with a texture id of -1 (none); the id is what the embedder answers.
        return arguments['hybrid'] == true ? null : 0;
      }
      return null;
    });
    for (var id = 0; id < 4; id++) {
      messenger.setMockMethodCallHandler(MethodChannel('com.cyl.cyl_tag_list/view/$id'), (call) async {
        listCalls.add(call);
        return null;
      });
    }
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<void> pump(WidgetTester tester, Widget list) async {
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: Center(child: SizedBox(width: 300, height: 300, child: list))));
    await tester.pump();
  }

  testWidgets('the parameter reaches the native list when it is made', (tester) async {
    await pump(tester, const CylTagListView(configuration: {}, animationContentMode: CylTagAnimationContentMode.scaleToFill));
    expect(created.single['animationContentMode'], 'scaleToFill');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('no parameter sends null: the native default decides', (tester) async {
    await pump(tester, const CylTagListView(configuration: {}));
    expect(created.single.containsKey('animationContentMode'), isTrue);
    expect(created.single['animationContentMode'], isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a subclass that overrides tagItemAnimationViewContentMode decides', (tester) async {
    await pump(tester, const _FillList(configuration: {}));
    expect(created.single['animationContentMode'], 'aspectFill');
    debugDefaultTargetPlatformOverride = null;
  });

  test('Hybrid Composition only for Rive and PAG icons (issue #9: the texture-layer view is faster)', () {
    expect(usesHybridComposition({'sections': [{'items': [{'title': 'a'}]}]}), isFalse);
    expect(usesHybridComposition({'sections': [{'items': [{'animation': 'Lottie/home.json'}]}]}), isFalse);
    expect(usesHybridComposition({'sections': [{'items': [{'animation': 'asset:house.RIV'}]}]}), isTrue);
    expect(usesHybridComposition({'sections': [{'items': [{'animation': 'https://x/y.pag'}]}]}), isTrue);
  });

  testWidgets('a list without Rive or PAG is a texture-layer view; with one, Hybrid Composition', (tester) async {
    await pump(tester, const CylTagListView(configuration: {}));
    expect(find.byType(AndroidView), findsOneWidget);
    await pump(tester, const CylTagListView(configuration: {'sections': [{'items': [{'animation': 'house.riv'}]}]}));
    expect(find.byType(AndroidView), findsNothing);
    expect(find.byType(PlatformViewLink), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the names are the configuration values of every platform', () {
    expect(CylTagAnimationContentMode.values.map((mode) => mode.name), ['aspectFit', 'aspectFill', 'scaleToFill']);
  });
}
