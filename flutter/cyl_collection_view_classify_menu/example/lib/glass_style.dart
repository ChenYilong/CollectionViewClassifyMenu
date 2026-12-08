import 'dart:math' as math;

import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// The example's looks, shared by its pages (docs/instructions/examples.md, "Liquid Glass first, and an animated
/// gradient behind the tab bar").

/// The one glass / flat switch of the example: true (Liquid Glass) at launch.
final ValueNotifier<bool> cylGlass = ValueNotifier<bool>(true);

/// The backdrop behind the tab bar and the tag lists, top left to bottom right: a light page in light mode, a dark page
/// in dark mode, so that each mode shows how the components' own colours sit on it (owner's rule and reference image,
/// 2026-11-30). Both are made from the two custom colours of the profile the running iTerm2 used on the owner's Mac
/// ("Background Color" #00033F, "Foreground Color" #00FFBC, read by the macOS session, sRGB).
///
/// Light: #00FFBC at 35% over white, to #00033F at 28% over white.
const List<String> cylLightGradientColors = ['#A6FFE7', '#B8B9CA'];

/// Dark: #00033F, to #00FFBC at 35% over it.
const List<String> cylDarkGradientColors = ['#00033F', '#005B6B'];

List<String> cylGradientColors(Brightness brightness) =>
    brightness == Brightness.dark ? cylDarkGradientColors : cylLightGradientColors;

/// The Flutter side of the gradient (behind the tab bar and everything the native lists do not cover).
LinearGradient cylPageGradient(Brightness brightness) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [for (final c in cylGradientColors(brightness)) Color(0xFF000000 | int.parse(c.substring(1), radix: 16))],
    );

/// The native side (read by the Android wrapper): the same gradient over the whole window, and the same waves, so the
/// two layers meet without a seam.
Map<String, Object?> cylBackdrop(Brightness brightness, {bool still = false}) => {
      'colors': cylGradientColors(brightness),
      'spansWindow': true,
      if (cylHasWaves)
        'waves': {
          'color': cylWaveColor,
          'opacities': cylWaveOpacities(brightness),
          'still': still,
        },
    };

/// The waves over the gradient (docs/instructions/examples.md, "The wave animation"). On Android the wrapper's backdrop
/// draws the same waves under a tag list. On iOS the wrapper draws no backdrop: the clear list shows Dart's waves.
bool get cylHasWaves =>
    defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

const String cylWaveColor = '#00FFBC';

List<double> cylWaveOpacities(Brightness brightness) =>
    brightness == Brightness.dark ? const [0.12, 0.2] : const [0.25, 0.4];

/// Holds the waves on their first frame in screenshot and automated test runs (`--dart-define=CYL_STILL=true`, or set
/// by a test): an endless animation stalls `pumpAndSettle` and makes screenshots differ.
bool cylStillBackdrop = const bool.fromEnvironment('CYL_STILL');

/// iOS reports "Reduce Motion" as `reduceMotion`, which `disableAnimations` does not include.
bool cylWavesAreStill(BuildContext context) =>
    cylStillBackdrop ||
    MediaQuery.disableAnimationsOf(context) ||
    WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion;

/// Each wave: its crest line's height above the bottom of the window and its swing (logical pixels), the seconds of one
/// cycle and the direction it travels. `CylWave` (Android) holds the same numbers.
const List<(double, double, int, int)> _waves = [(170, 22, 8, 1), (120, 30, 12, -1)];

/// The two translucent waves at the bottom of the window, each moving one window width per cycle, so there is no seam.
/// Their phase comes from the wall clock, which the native backdrop reads too.
class CylWaves extends StatefulWidget {
  const CylWaves({super.key});

  @override
  State<CylWaves> createState() => _CylWavesState();
}

class _CylWavesState extends State<CylWaves> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final ValueNotifier<int> _now = ValueNotifier<int>(0);
  // No frames are made while the app is in the background, so the waves stop there and resume with it.
  late final Ticker _ticker = createTicker((_) => _now.value = DateTime.now().millisecondsSinceEpoch);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startOrStop();
  }

  // A change of iOS's "Reduce Motion" changes no inherited widget.
  @override
  void didChangeAccessibilityFeatures() => _startOrStop();

  void _startOrStop() {
    if (cylWavesAreStill(context)) {
      _ticker.stop();
      _now.value = 0;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _WavePainter(_now, cylWaveOpacities(Theme.of(context).brightness)),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.now, this.opacities) : super(repaint: now);

  final ValueNotifier<int> now;
  final List<double> opacities;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _waves.length; i++) {
      final (crest, swing, seconds, direction) = _waves[i];
      final phase = (now.value % (seconds * 1000)) / (seconds * 1000);
      double y(double x) => size.height - crest + swing * math.sin(2 * math.pi * (x / size.width + direction * phase));
      final path = Path()..moveTo(0, y(0));
      for (var step = 1; step <= 48; step++) {
        final x = size.width * step / 48;
        path.lineTo(x, y(x));
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF00FFBC).withValues(alpha: opacities[i]));
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => !listEquals(old.opacities, opacities);
}

/// What the switch changes on a tag list: the tags and section cards in Liquid Glass or flat, and a clear list so that
/// the backdrop shows. No colour of a tag or a title is set: the library's own light and dark colours are what the
/// example is there to show.
Map<String, Object?> cylTagStyle(bool glass) {
  final look = glass ? 'liquidGlass' : 'flat';
  return {
    'backgroundStyle': look,
    'sectionBackgroundStyle': look,
    'backgroundColor': '#00000000',
  };
}

/// A [CylTagListView] in the example's current look: [configuration] plus the gradient backdrop of the system's light
/// or dark mode and the style of [cylGlass]. A change of either restyles the native list in place, so its selection
/// stays.
class CylStyledTagList extends StatefulWidget {
  const CylStyledTagList({
    super.key,
    required this.configuration,
    this.controller,
    this.onTap,
    this.onSelectionChanged,
    this.onContentHeightChanged,
    this.bottomOverlayInset = 0,
  });

  /// The list's configuration; its `style` holds only what both looks share (item height, image size).
  final Map<String, Object?> configuration;
  final CylTagListController? controller;
  final ValueChanged<CylTagTap>? onTap;
  final ValueChanged<List<CylTagTap>>? onSelectionChanged;
  final ValueChanged<double>? onContentHeightChanged;

  /// See [CylTagListView.bottomOverlayInset].
  final double bottomOverlayInset;

  @override
  State<CylStyledTagList> createState() => _CylStyledTagListState();
}

class _CylStyledTagListState extends State<CylStyledTagList> {
  late final CylTagListController _controller = widget.controller ?? CylTagListController();
  Brightness? _brightness;
  bool _still = false;

  Map<String, Object?> get _style => {
        ...?(widget.configuration['style'] as Map<String, Object?>?),
        // One card per section, drawn by the library.
        'sectionStyle': 'insetGrouped',
        ...cylTagStyle(cylGlass.value),
      };

  void _restyle() {
    _controller.applyConfiguration({'style': _style, 'backdrop': cylBackdrop(_brightness!, still: _still)});
  }

  @override
  void initState() {
    super.initState();
    cylGlass.addListener(_restyle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    final still = cylWavesAreStill(context);
    final changed = _brightness != null && (_brightness != brightness || _still != still);
    _brightness = brightness;
    _still = still;
    if (changed) _restyle();
  }

  @override
  void dispose() {
    cylGlass.removeListener(_restyle);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CylTagListView(
      configuration: {
        ...widget.configuration,
        'backdrop': cylBackdrop(_brightness!, still: _still),
        'style': _style,
      },
      controller: _controller,
      onTap: widget.onTap,
      onSelectionChanged: widget.onSelectionChanged,
      onContentHeightChanged: widget.onContentHeightChanged,
      bottomOverlayInset: widget.bottomOverlayInset,
    );
  }
}
