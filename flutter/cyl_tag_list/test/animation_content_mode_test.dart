import 'dart:async';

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
    for (var id = 0; id < 32; id++) {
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

  // PR #74 review (second round): the mode changed after the first build and before the native view existed. The call
  // was dropped (no channel yet) and the view kept the creation parameters of its first build.
  testWidgets('a mode changed before the native view exists is sent when it is created', (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final creation = Completer<void>();
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (call.method == 'create') {
        final params = (call.arguments as Map)['params'];
        if (params is Uint8List) created.add(codec.decodeMessage(ByteData.sublistView(params)) as Map<Object?, Object?>);
        await creation.future; // the native side is still making the view
        return 0;
      }
      return null;
    });
    await pump(tester, const CylTagListView(configuration: {}, animationContentMode: CylTagAnimationContentMode.aspectFit));
    expect(created.single['animationContentMode'], 'aspectFit');
    await pump(tester, const CylTagListView(configuration: {}, animationContentMode: CylTagAnimationContentMode.scaleToFill));
    expect(listCalls.where((call) => call.method == 'setAnimationContentMode'), isEmpty, reason: 'no view to send it to yet');
    creation.complete();
    await tester.pump();
    await tester.pump();
    final sent = listCalls.where((call) => call.method == 'setAnimationContentMode').map((call) => call.arguments).toList();
    expect(sent, ['scaleToFill'], reason: 'the created view has the first build\'s mode: the new one is sent once');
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
    // PR #74 review, item 10: a query or a fragment after the file name.
    expect(usesHybridComposition({'sections': [{'items': [{'animation': 'https://x/y.riv?v=2'}]}]}), isTrue);
    expect(usesHybridComposition({'sections': [{'items': [{'animation': 'https://x/y.PAG#frame'}]}]}), isTrue);
    expect(usesHybridComposition({'sections': [{'items': [{'animation': 'https://x/y.json?file=a.riv'}]}]}), isFalse);
  });

  testWidgets('a list without Rive or PAG is a texture-layer view; with one, Hybrid Composition', (tester) async {
    await pump(tester, const CylTagListView(configuration: {}));
    expect(find.byType(AndroidView), findsOneWidget);
    await pump(tester, const CylTagListView(key: ValueKey('rive'), configuration: {'sections': [{'items': [{'animation': 'house.riv'}]}]}));
    expect(find.byType(AndroidView), findsNothing);
    expect(find.byType(PlatformViewLink), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the list moves to Hybrid Composition once, when a Rive or PAG file appears, and never back', (tester) async {
    const rive = {'sections': [{'items': [{'animation': 'house.riv'}]}]};
    await pump(tester, const CylTagListView(configuration: {}));
    expect(find.byType(AndroidView), findsOneWidget);
    expect(created.length, 1);
    await pump(tester, const CylTagListView(configuration: rive));
    expect(find.byType(PlatformViewLink), findsOneWidget, reason: 'Rive needs Hybrid Composition to show at rest');
    expect(created.length, 2);
    await pump(tester, const CylTagListView(configuration: {}));
    expect(find.byType(PlatformViewLink), findsOneWidget, reason: 'no move back');
    await pump(tester, const CylTagListView(configuration: rive));
    expect(created.length, 2, reason: 'the native list is not made again');
    debugDefaultTargetPlatformOverride = null;
  });

  // PR #74: a texture-layer view as tall as a long list is larger than the GPU's largest texture and was drawn black
  // (500 tags on an Android 15 emulator); a list as tall as its content is composed as before issue #9.
  testWidgets('a sizesToContent list starts with Hybrid Composition, and moves to it when the mode is turned on', (tester) async {
    Widget list({required bool sizesToContent, bool? hybrid}) => Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(
            child: CylTagListView(
                configuration: const {}, sizesToContent: sizesToContent, androidHybridComposition: hybrid),
          ),
        );
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(list(sizesToContent: true));
    expect(find.byType(PlatformViewLink), findsOneWidget);
    expect(find.byType(AndroidView), findsNothing);
    // The app's own choice still wins.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(list(sizesToContent: true, hybrid: false));
    expect(find.byType(AndroidView), findsOneWidget);
    // Turned on later: one move, as for a Rive file.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: const SizedBox(width: 300, height: 300, child: CylTagListView(configuration: {}))));
    expect(find.byType(AndroidView), findsOneWidget);
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: const SizedBox(width: 300, height: 300, child: CylTagListView(configuration: {}, sizesToContent: true))));
    expect(find.byType(PlatformViewLink), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('androidHybridComposition: false keeps the texture-layer view', (tester) async {
    await pump(tester, const CylTagListView(configuration: {}, androidHybridComposition: false));
    await pump(tester, const CylTagListView(androidHybridComposition: false,
        configuration: {'sections': [{'items': [{'animation': 'house.riv'}]}]}));
    expect(find.byType(AndroidView), findsOneWidget);
    expect(created.length, 1);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('androidHybridComposition overrides the detection', (tester) async {
    await pump(tester, const CylTagListView(configuration: {}, androidHybridComposition: true));
    expect(find.byType(PlatformViewLink), findsOneWidget);
    await pump(tester, const CylTagListView(key: ValueKey('texture'), androidHybridComposition: false,
        configuration: {'sections': [{'items': [{'animation': 'house.riv'}]}]}));
    expect(find.byType(AndroidView), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a new content mode is sent to the HarmonyOS list too, which answers it', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    final before = CylTagListView.platformViewBuilder;
    final sent = <MethodCall>[];
    CylTagListView.platformViewBuilder = (viewType, params, onCreated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onCreated(3));
      return const SizedBox.expand();
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.cyl.cyl_tag_list/view/3'), (call) async {
      sent.add(call);
      return null;
    });
    await pump(tester, const CylTagListView(configuration: {}));
    await tester.pump();
    await pump(tester, const CylTagListView(configuration: {}, animationContentMode: CylTagAnimationContentMode.aspectFill));
    expect(sent.where((call) => call.method == 'setAnimationContentMode').single.arguments, 'aspectFill');
    CylTagListView.platformViewBuilder = before;
    debugDefaultTargetPlatformOverride = null;
  });

  // PR #74 review, third round: a list as tall as its content, inside a horizontal PageView inside the page's vertical
  // scroll view. The nearest scrollable is the horizontal one; the part on screen must still follow the vertical scroll.
  testWidgets('sizesToContent follows the vertical scroll view above a horizontal one', (tester) async {
    final vertical = ScrollController();
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 300,
          height: 300,
          child: SingleChildScrollView(
            controller: vertical,
            child: SizedBox(
              height: 2000,
              child: PageView(children: const [CylTagListView(configuration: {}, sizesToContent: true)]),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    // The native list reports its content height (to whichever view id this test's list got).
    const methods = StandardMethodCodec();
    for (var id = 0; id < 32; id++) {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'com.cyl.cyl_tag_list/view/$id', methods.encodeMethodCall(const MethodCall('onContentHeight', 3000.0)), (_) {});
    }
    await tester.pump();
    await tester.pump();
    List<Object?> rects() => listCalls.where((call) => call.method == 'setVisibleRect').map((call) => call.arguments).toList();
    expect(rects().last, [0.0, 300.0]);
    vertical.jumpTo(500);
    await tester.pump();
    expect(rects().last, [500.0, 800.0]);
    // sizesToContent turned off: the native list scrolls itself again, and the scroll view is no longer followed.
    final count = rects().length;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 300,
          height: 300,
          child: SingleChildScrollView(
            controller: vertical,
            child: SizedBox(height: 2000, child: PageView(children: const [CylTagListView(configuration: {})])),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(rects().last, isNull);
    vertical.jumpTo(100);
    await tester.pump();
    expect(rects().length, count + 1);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the names are the configuration values of every platform', () {
    expect(CylTagAnimationContentMode.values.map((mode) => mode.name), ['aspectFit', 'aspectFill', 'scaleToFill']);
  });
}
