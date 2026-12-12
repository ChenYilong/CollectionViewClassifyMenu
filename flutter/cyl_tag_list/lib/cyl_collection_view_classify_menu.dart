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

/// Whether the Android list needs Hybrid Composition: a tag plays a Rive (`.riv`) or PAG (`.pag`) file, whose views are
/// TextureViews that a texture-layer platform view does not show at rest. Any string of the configuration counts (item
/// `animation`, style keys); a query or a fragment after the file name is ignored (`…/y.riv?v=2`).
@visibleForTesting
bool usesHybridComposition(Object? configuration) {
  if (configuration is String) {
    final end = configuration.indexOf(RegExp('[?#]'));
    final value = (end < 0 ? configuration : configuration.substring(0, end)).toLowerCase();
    return value.endsWith('.riv') || value.endsWith('.pag');
  }
  if (configuration is Map) return configuration.values.any(usesHybridComposition);
  if (configuration is Iterable) return configuration.any(usesHybridComposition);
  return false;
}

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

/// Where a tag is in the list (a deleted tag has no title any more).
class CylTagPosition {
  const CylTagPosition({required this.section, required this.item});

  final int section;
  final int item;
}

/// A section that was expanded or collapsed (`CYLMenuDelegate.menu(_:didChangeExpanded:inSection:)`).
class CylSectionExpansion {
  const CylSectionExpansion({required this.section, required this.expanded});

  final int section;
  final bool expanded;
}

/// The display mode of a tag's animated icon, CYLTabBarController's `tabBarItemAnimationViewContentMode()` for tags
/// (iOS `UIView.ContentMode`, Android `ImageView.ScaleType`). [name] is the configuration value (`style.animationContentMode`).
enum CylTagAnimationContentMode {
  /// Fits the whole animation, keeping its aspect ratio (the default: iOS `.scaleAspectFit`, Android `FIT_CENTER`).
  aspectFit,

  /// Fills the icon slot, keeping the aspect ratio and cropping (iOS `.scaleAspectFill`, Android `CENTER_CROP`).
  aspectFill,

  /// Stretches to the icon slot (iOS `.scaleToFill`, Android `FIT_XY`).
  scaleToFill,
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
/// The display mode of the animated icons, in the order the native list asks (as CYLTabBarController's
/// `tabBarItemAnimationViewContentMode()`, an open method with a default):
/// 1. `style.animationContentMode` in the configuration (also a section's or an item's style): 'aspectFit', 'aspectFill' or
///    'scaleToFill' ([CylTagAnimationContentMode.name]; `CYLMenuStyle.animationContentMode`);
/// 2. else this widget's [tagItemAnimationViewContentMode], the counterpart of overriding the native host's open
///    `tagItemAnimationViewContentMode()`: [animationContentMode] by default, or a subclass's override;
/// 3. else the tab bar controller's `tabBarItemAnimationViewContentMode()` on the native side, else 'aspectFit'.
class CylTagListView extends StatefulWidget {
  const CylTagListView({
    super.key,
    required this.configuration,
    this.controller,
    this.onTap,
    this.onLongPress,
    this.onTagDeleted,
    this.onExpandedChanged,
    this.onContentHeightChanged,
    this.onSelectionChanged,
    this.sizesToContent = false,
    this.bottomOverlayInset = 0,
    this.animationContentMode,
    this.androidHybridComposition,
  });

  /// Android only: how the native list is composed. Null (default): the faster texture-layer view until [configuration]
  /// names a Rive (`.riv`) or PAG (`.pag`) file, then Hybrid Composition, which those icons need to show at rest. A
  /// list with [sizesToContent] starts with Hybrid Composition: a texture-layer view as tall as a long list is larger
  /// than the GPU's largest texture and is drawn black. The
  /// list moves to Hybrid Composition at most once (the native list is made again then, and loses its selection and
  /// scroll position) and never moves back, so a configuration that gains and loses such a file does not make the list
  /// again each time. Pass true to start with Hybrid Composition: for a list that gets Rive or PAG icons later through
  /// [CylTagListController.applyConfiguration] (which this widget does not see), or to avoid the one remake. Pass false
  /// to keep the texture-layer view whatever the configuration names (with [sizesToContent], only for a list that stays
  /// shorter than the device's largest texture, a few screens).
  final bool? androidHybridComposition;

  /// The display mode of the animated icons for this list (see the class comment); null (default): the native default.
  final CylTagAnimationContentMode? animationContentMode;

  /// CYLTabBarController's `tabBarItemAnimationViewContentMode()` for this list: [animationContentMode] by default. A subclass
  /// may override it to choose the mode; a tag's `style.animationContentMode` still comes first. Changing what it returns
  /// rebuilds the animated icons.
  CylTagAnimationContentMode? tagItemAnimationViewContentMode() => animationContentMode;

  final Map<String, Object?> configuration;
  final CylTagListController? controller;
  final ValueChanged<CylTagTap>? onTap;

  /// Called when the user long presses a tag and the press is reported (`longPressAction` "report", part of the default;
  /// `CYLMenuDelegate.menu(_:didLongPressItemAt:)`).
  final ValueChanged<CylTagTap>? onLongPress;

  /// Called after the delete indicator of a deletable item (`deletable`) removed it (`menu(_:didDeleteItemAt:)`): where it was.
  final ValueChanged<CylTagPosition>? onTagDeleted;

  /// Called after a section was expanded or collapsed by the user or the app (`menu(_:didChangeExpanded:inSection:)`).
  final ValueChanged<CylSectionExpansion>? onExpandedChanged;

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
  /// Android: latched (PR #74 review, item 10), see [CylTagListView.androidHybridComposition].
  late bool _hybridComposition = _wantsHybridComposition();

  /// A list as tall as its content also needs it: the texture-layer view draws the whole view into one texture, and a
  /// list taller than the GPU's largest texture was drawn black or not at all (PR #74: 500 tags, 12,553 logical pixels,
  /// black on an Android 15 emulator whose limit is 16,384 pixels; with Hybrid Composition, as before issue #9, it shows).
  bool _wantsHybridComposition() =>
      widget.androidHybridComposition ?? (widget.sizesToContent || usesHybridComposition(widget.configuration));
  MethodChannel? _channel;
  double? _contentHeight;

  @override
  void didUpdateWidget(CylTagListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only towards Hybrid Composition: moving back would make the native list again for no visible gain.
    if (!_hybridComposition && _wantsHybridComposition()) _hybridComposition = true;
    if (oldWidget.bottomOverlayInset != widget.bottomOverlayInset) _sendBottomOverlayInset();
    if (oldWidget.tagItemAnimationViewContentMode() != widget.tagItemAnimationViewContentMode()) _sendAnimationContentMode();
    if (oldWidget.sizesToContent != widget.sizesToContent) {
      // The scroll listener follows the new value; a list that scrolls itself again shows by its own offset
      // (PR #74 review: the listener was only set when the dependencies changed).
      _followScrolling();
      if (!widget.sizesToContent && defaultTargetPlatform == TargetPlatform.android) {
        _sentVisibleRect = null;
        _channel?.invokeMethod<void>('setVisibleRect', null);
      }
    }
  }

  void _sendAnimationContentMode() {
    // HarmonyOS is the platform view of `platformViewBuilder` (package cyl_collection_view_classify_menu_ohos), which answers it
    // too (PR #74 review, item 12: it did not, and the call ended in an unawaited MissingPluginException). Its list keeps
    // the mode; the HarmonyOS animated item draws every animation aspect-fit for now.
    final known = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android;
    if (!known && CylTagListView.platformViewBuilder == null) return;
    final channel = _channel;
    if (channel == null) return;
    _nativeContentMode = widget.tagItemAnimationViewContentMode()?.name;
    channel.invokeMethod<void>('setAnimationContentMode', _nativeContentMode);
  }

  void _sendBottomOverlayInset() {
    // HarmonyOS is the platform view of `platformViewBuilder` (package cyl_collection_view_classify_menu_ohos), which answers it too.
    final known = defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android;
    if (!known && CylTagListView.platformViewBuilder == null) return;
    _channel?.invokeMethod<void>('setBottomOverlayInset', widget.bottomOverlayInset);
  }

  /// The scroll positions around the list while it [CylTagListView.sizesToContent] (Android, issue #9): every scrollable
  /// above it, nearest first. Only the nearest was followed, so a list inside a horizontal `PageView` or `TabBarView` within
  /// the page's vertical scroll view never heard the page scroll (PR #74 review, third round).
  List<ScrollPosition> _scrollPositions = const [];
  List<double>? _sentVisibleRect;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _followScrolling();
  }

  /// Android only: a list as tall as its content is scrolled by Flutter, which the native list cannot see. It keeps tag views
  /// only near the part on screen, so the part on screen is sent to it (`setVisibleRect`, dp in the list's coordinates) on every
  /// scroll. iOS needs nothing: the platform view there is a real UIView inside the scroll view.
  void _followScrolling() {
    final positions = <ScrollPosition>[];
    if (widget.sizesToContent && defaultTargetPlatform == TargetPlatform.android) {
      for (var scrollable = Scrollable.maybeOf(context); scrollable != null; scrollable = Scrollable.maybeOf(scrollable.context)) {
        positions.add(scrollable.position);
      }
    }
    var same = positions.length == _scrollPositions.length;
    for (var i = 0; same && i < positions.length; i++) {
      same = identical(positions[i], _scrollPositions[i]);
    }
    if (same) return;
    for (final position in _scrollPositions) {
      position.removeListener(_sendVisibleRect);
    }
    _scrollPositions = positions;
    for (final position in positions) {
      position.addListener(_sendVisibleRect);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _sendVisibleRect());
  }

  void _sendVisibleRect() {
    if (!mounted || _channel == null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    // The part inside every vertical viewport above the list (a horizontal one does not cut the list's height).
    var visibleTop = 0.0;
    var visibleBottom = box.size.height;
    var vertical = false;
    for (final position in _scrollPositions) {
      if (position.axis != Axis.vertical) continue;
      final viewport = position.context.notificationContext?.findRenderObject() as RenderBox?;
      if (viewport == null || !viewport.attached || !viewport.hasSize) continue;
      vertical = true;
      final top = viewport.globalToLocal(box.localToGlobal(Offset.zero)).dy;
      visibleTop = visibleTop > -top ? visibleTop : -top;
      visibleBottom = visibleBottom < viewport.size.height - top ? visibleBottom : viewport.size.height - top;
    }
    if (!vertical) return;
    visibleTop = visibleTop.clamp(0.0, box.size.height);
    visibleBottom = visibleBottom.clamp(visibleTop, box.size.height);
    final rect = [visibleTop.roundToDouble(), visibleBottom.roundToDouble()];
    if (_sentVisibleRect != null && _sentVisibleRect![0] == rect[0] && _sentVisibleRect![1] == rect[1]) return;
    _sentVisibleRect = rect;
    _channel?.invokeMethod<void>('setVisibleRect', rect);
  }

  @override
  void dispose() {
    for (final position in _scrollPositions) {
      position.removeListener(_sendVisibleRect);
    }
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
    // The same for the content mode: the native view keeps the creation parameters of the first build (PR #74 review).
    if (_nativeContentMode != widget.tagItemAnimationViewContentMode()?.name) _sendAnimationContentMode();
    _sentVisibleRect = null;
    _followScrolling();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sendVisibleRect());
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'onContentHeight' && call.arguments is num) {
      final height = (call.arguments as num).toDouble();
      if (widget.sizesToContent && mounted) {
        setState(() => _contentHeight = height);
        WidgetsBinding.instance.addPostFrameCallback((_) => _sendVisibleRect());
      }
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
    if (call.method == 'onLongPress' && call.arguments is Map) {
      final arguments = call.arguments as Map;
      widget.onLongPress?.call(CylTagTap(
        section: arguments['section'] as int,
        item: arguments['item'] as int,
        title: arguments['title'] as String,
      ));
      return;
    }
    if (call.method == 'onDelete' && call.arguments is Map) {
      final arguments = call.arguments as Map;
      widget.onTagDeleted?.call(CylTagPosition(section: arguments['section'] as int, item: arguments['item'] as int));
      return;
    }
    if (call.method == 'onExpandedChanged' && call.arguments is Map) {
      final arguments = call.arguments as Map;
      widget.onExpandedChanged?.call(CylSectionExpansion(section: arguments['section'] as int, expanded: arguments['expanded'] as bool));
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

  /// The content mode the native list has: that of the first build's creation parameters, then the last one sent.
  String? _nativeContentMode;
  bool _creationParamsBuilt = false;

  Widget _platformView() {
    if (!_creationParamsBuilt) {
      _creationParamsBuilt = true;
      _nativeContentMode = widget.tagItemAnimationViewContentMode()?.name;
    }
    final creationParams = <String, Object?>{
      'configuration': widget.configuration,
      'bottomOverlayInset': widget.bottomOverlayInset,
      'animationContentMode': widget.tagItemAnimationViewContentMode()?.name,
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
        if (!_hybridComposition) {
          // Issue #9: no Rive or PAG icon, so the texture-layer platform view, which Flutter composes on its own; Hybrid
          // Composition joined every Flutter frame to the Android view's (10,000 tags flung at 32-50 fps on the emulator).
          return AndroidView(
            viewType: _viewType,
            creationParams: creationParams,
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _onCreated,
            layoutDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
          );
        }
        // Hybrid Composition, as CYLTabBarController's cyl_tab_bar_controller hosts its animation views: the tags' Rive icons
        // are TextureViews (rive-android), and in a texture-layer platform view (AndroidView) their new frames reached
        // the screen only when something else redrew the view, so the Rive icons stayed empty at rest
        // (CYLTabBarController docs/Animated-Item.md B26). PAG's view is a TextureView as well.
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
