/// Flutter wrapper of the native `CYLTagListView` (iOS, Swift) and its Kotlin port (Android): the same tag list, the
/// same configuration map (`CYLTagListKey`, `CYLTagSectionKey`, `CYLTagItemKey`…), the same animated icons.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const String _viewType = 'com.cyl.cyl_tag_list/view';

/// Drives the animated icons of a [CylTagListView]: Play all, the speed and the loop switch of
/// docs/example-demo-rules.md. Every call acts at once, also on animations that are playing.
class CylTagListController {
  MethodChannel? _channel;

  /// Whether a [CylTagListView] uses this controller now.
  bool get isAttached => _channel != null;

  void _attach(MethodChannel channel) => _channel = channel;

  void _detach() => _channel = null;

  /// Plays every animated icon on screen from progress 0.
  Future<void> playAll() => _invoke('playAll');

  /// Sets the playback speed of every animated icon (1 is the file's own speed).
  Future<void> setSpeed(double speed) => _invoke('setSpeed', speed);

  /// Repeats the animated icons after they start playing; false plays them once.
  Future<void> setLoops(bool loops) => _invoke('setLoops', loops);

  /// Applies a configuration map to the existing list; keys that are missing keep their values.
  Future<void> applyConfiguration(Map<String, Object?> configuration) => _invoke('applyConfiguration', configuration);

  /// The native list's content height in logical pixels (0 before its first layout).
  Future<double> contentHeight() async => (await _channel?.invokeMethod<num>('contentHeight'))?.toDouble() ?? 0;

  /// What the native list holds now: `speed` (null while the style's own speed is used), `loops` and `tagCount`.
  Future<Map<String, Object?>> state() async {
    final result = await _channel?.invokeMapMethod<String, Object?>('state');
    if (result == null) return const <String, Object?>{};
    // A double on every platform: ArkTS has one number type, so HarmonyOS sends 4 for 4.0.
    final speed = result['speed'];
    if (speed is num) result['speed'] = speed.toDouble();
    return result;
  }

  Future<void> _invoke(String method, [Object? arguments]) async {
    await _channel?.invokeMethod<void>(method, arguments);
  }
}

/// A tag the user tapped.
class CylTagTap {
  const CylTagTap({required this.section, required this.item, required this.title});

  final int section;
  final int item;
  final String title;
}

/// The native tag list. [configuration] is the dictionary of `CYLTagListView(configuration:)`: strings for every key
/// ("multiple", "#07C160", "system:house"); a string "asset:" followed by a Flutter asset key is replaced by the asset's file path
/// on the device (animations, images).
///
/// `backdrop` (this wrapper, Android only): `{'colors': ['#RRGGBB', ...], 'stops': [...], 'spansWindow': true}` draws
/// a gradient behind the native list, which its Liquid Glass tags and section cards sample: Android's glass cannot
/// sample Flutter's own picture. The gradient runs from top left to bottom right. `stops` (one per color) and
/// `spansWindow` (over the whole window, to continue a gradient the app draws; otherwise over the list) are optional.
/// Give the list a clear `style.backgroundColor` ('#00000000') so the backdrop shows. iOS ignores the key.
///
/// `style.animationContentMode`: the display mode of animated icons, 'aspectFit', 'aspectFill', 'center' or 'scaleToFill'
/// (`CYLMenuStyle.animationContentMode`). Unset follows the tab bar controller's `tabBarItemAnimationViewContentMode()`,
/// else 'aspectFit'.
class CylTagListView extends StatefulWidget {
  const CylTagListView({
    super.key,
    required this.configuration,
    this.controller,
    this.onTap,
    this.onContentHeightChanged,
    this.onSelectionChanged,
    this.sizesToContent = false,
    this.bottomOverlayInset = 0,
  });

  final Map<String, Object?> configuration;
  final CylTagListController? controller;
  final ValueChanged<CylTagTap>? onTap;

  /// Called with the native list's content height (logical pixels) whenever it changes: after layout, a fold or
  /// unfold, or a new configuration.
  final ValueChanged<double>? onContentHeightChanged;

  /// Called with every selected tag, in order, whenever the selection changes (a tap that selects or deselects, an
  /// exclusive item clearing its section).
  final ValueChanged<List<CylTagTap>>? onSelectionChanged;

  /// True makes the view as tall as the native list's content (it follows folds and unfolds), for a list placed in
  /// a column above other content; false (default) fills the height its parent gives it and scrolls inside.
  /// True makes every tag a live native view: fine for a short list, but a long one (issue #9: thousands of tags) should
  /// keep the default, where only the tags near the screen get views.
  final bool sizesToContent;

  /// How much of the view's bottom edge the app covers, in logical pixels, home indicator included: for a list that
  /// runs under a tab bar (`Scaffold.extendBody`), pass `MediaQuery.paddingOf(context).bottom` and do not inset the
  /// view with a `SafeArea` at the bottom. The list draws and scrolls under the bar; its last row scrolls above it.
  /// iOS, Android and HarmonyOS (`CYLTagListView.bottomOverlayInset`; on HarmonyOS through `cyl_collection_view_classify_menu_ohos`).
  final double bottomOverlayInset;

  /// Builds the native view on a platform this package does not know (HarmonyOS: package `cyl_collection_view_classify_menu_ohos` sets it
  /// at startup); receives the view type, the creation parameters and the callback that attaches the method channel.
  static Widget Function(String viewType, Map<String, Object?> creationParams, void Function(int id) onCreated)?
      platformViewBuilder;

  @override
  State<CylTagListView> createState() => _CylTagListViewState();
}

class _CylTagListViewState extends State<CylTagListView> {
  MethodChannel? _channel;
  double? _contentHeight;

  @override
  void didUpdateWidget(CylTagListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bottomOverlayInset != widget.bottomOverlayInset) _sendBottomOverlayInset();
  }

  void _sendBottomOverlayInset() {
    // HarmonyOS is the platform view of `platformViewBuilder` (package cyl_collection_view_classify_menu_ohos), which answers it too.
    final known = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android;
    if (!known && CylTagListView.platformViewBuilder == null) return;
    _channel?.invokeMethod<void>('setBottomOverlayInset', widget.bottomOverlayInset);
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onCreated(int id) {
    final channel = MethodChannel('$_viewType/$id');
    channel.setMethodCallHandler(_onCall);
    _channel = channel;
    widget.controller?._attach(channel);
    // It may have changed while the native view was being created.
    _sendBottomOverlayInset();
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'onContentHeight' && call.arguments is num) {
      final height = (call.arguments as num).toDouble();
      if (widget.sizesToContent && mounted) setState(() => _contentHeight = height);
      widget.onContentHeightChanged?.call(height);
      return;
    }
    if (call.method == 'onSelectionChanged' && call.arguments is List) {
      widget.onSelectionChanged?.call([
        for (final item in (call.arguments as List).cast<Map>())
          CylTagTap(section: item['section'] as int, item: item['item'] as int, title: item['title'] as String),
      ]);
      return;
    }
    if (call.method == 'onTap' && call.arguments is Map) {
      final arguments = call.arguments as Map;
      widget.onTap?.call(CylTagTap(
        section: arguments['section'] as int,
        item: arguments['item'] as int,
        title: arguments['title'] as String,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = _platformView();
    // Height 1 until the native list reports its content height (it needs a width to lay out first).
    return widget.sizesToContent ? SizedBox(height: _contentHeight ?? 1, child: view) : view;
  }

  Widget _platformView() {
    final creationParams = <String, Object?>{
      'configuration': widget.configuration,
      'bottomOverlayInset': widget.bottomOverlayInset,
    };
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: _viewType,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onCreated,
        );
      case TargetPlatform.android:
        // Hybrid Composition, as CYLTabBarController's cyl_tab_bar_controller hosts its animation views: the tags' Rive icons
        // are TextureViews (rive-android), and in a texture-layer platform view (AndroidView) their new frames reached
        // the screen only when something else redrew the view, so the Rive icons stayed empty at rest
        // (CYLTabBarController docs/Animated-Item.md B26).
        return PlatformViewLink(
          viewType: _viewType,
          surfaceFactory: (context, controller) => AndroidViewSurface(
            controller: controller as AndroidViewController,
            gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
            hitTestBehavior: PlatformViewHitTestBehavior.opaque,
          ),
          onCreatePlatformView: (params) {
            final controller = PlatformViewsService.initExpensiveAndroidView(
              id: params.id,
              viewType: _viewType,
              layoutDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
              creationParams: creationParams,
              creationParamsCodec: const StandardMessageCodec(),
            );
            controller
              ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
              ..addOnPlatformViewCreatedListener(_onCreated)
              ..create();
            return controller;
          },
        );
      default:
        final builder = CylTagListView.platformViewBuilder;
        if (builder != null) return builder(_viewType, creationParams, _onCreated);
        return const Center(child: Text('CylTagListView supports iOS, Android and HarmonyOS'));
    }
  }
}
