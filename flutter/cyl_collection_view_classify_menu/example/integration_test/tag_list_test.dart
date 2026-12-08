import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:cyl_collection_view_classify_menu_example/glass_style.dart';
import 'package:cyl_collection_view_classify_menu_example/main.dart';
import 'package:cyl_collection_view_classify_menu_example/strings.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The waves hold their first frame in test runs.
  cylStillBackdrop = true;

  testWidgets('the native tag list is shown and the playback controls reach it', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump(const Duration(seconds: 1));

    final listFinder = find.byType(CylTagListView);
    expect(listFinder, findsOneWidget);
    // The page's controller is the one the list attached to its native view.
    final page = tester.state<State<TagListPage>>(find.byType(TagListPage));
    final controller = (page as dynamic).controller as CylTagListController;
    expect(controller.isAttached, isTrue, reason: 'the platform view was created and its channel attached');

    // The page is full screen: the list reaches the screen's bottom edge, under the tab bar, and knows how much of it
    // the bar covers. The backdrop behind the bar looks right either way, so only the geometry shows a cut-off page.
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final covered = MediaQuery.paddingOf(tester.element(find.byType(TagListPage))).bottom;
    expect(covered, greaterThan(tester.view.viewPadding.bottom / tester.view.devicePixelRatio),
        reason: 'the tab bar covers more than the home indicator');
    expect(tester.getRect(listFinder).bottom, closeTo(screen.height, 0.5), reason: 'not cut off at the bar\'s top');
    expect((await controller.state())['bottomOverlayInset'], closeTo(covered, 0.5));

    var state = await controller.state();
    expect(state['tagCount'], 21, reason: 'the native list holds the configuration\'s 4 Lottie, 3 Rive, 4 SVGA and 10 plain tags');
    expect(state['loops'], false);

    // Dart controls -> native list, at once.
    // The drag starts on the thumb: the iOS slider (Slider.adaptive) takes no other drag. Speed 1x is a fifth of the
    // way from 0.25x to 4x, on a track inset from the slider's edges.
    final slider = tester.getRect(find.byType(Slider));
    const inset = 22.0;
    final thumb = Offset(slider.left + inset + (slider.width - 2 * inset) * 0.2, slider.center.dy);
    await tester.dragFrom(thumb, const Offset(120, 0));
    await tester.pump();
    state = await controller.state();
    expect(state['speed'], isA<double>());
    expect((state['speed'] as double), greaterThan(1), reason: 'the slider moved to a faster speed');
    expect(((state['speed'] as double) * 4).roundToDouble(), (state['speed'] as double) * 4, reason: 'steps of 0.25');

    await tester.tap(find.byKey(const Key('loopSwitch')));
    await tester.pump();
    state = await controller.state();
    expect(state['loops'], true);

    await tester.tap(find.text(cylString('全部播放')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('loopSwitch')));
    await tester.pump();
    state = await controller.state();
    expect(state['loops'], false);

    // Liquid Glass first; the one switch restyles the same native list, to flat and back.
    final glassSwitch = find.byKey(const Key('glassSwitch'));
    expect(tester.widget<Switch>(glassSwitch).value, isTrue, reason: 'the example opens in Liquid Glass');
    for (final glass in [false, true]) {
      await tester.tap(glassSwitch);
      await tester.pump(const Duration(milliseconds: 500));
      expect(cylGlass.value, glass);
      expect((await controller.state())['tagCount'], 21, reason: 'the restyled list keeps its tags');
    }

    // A later configuration reaches the same native list (HarmonyOS answered MissingPluginException before).
    await controller.applyConfiguration({
      'sections': [
        {
          'title': 'applied',
          'items': [
            {'title': 'a'},
            {'title': 'b'}
          ]
        }
      ]
    });
    await tester.pump(const Duration(milliseconds: 500));
    expect((await controller.state())['tagCount'], 2);
  });
}
