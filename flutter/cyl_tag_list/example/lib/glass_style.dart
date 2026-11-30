import 'package:cyl_tag_list/cyl_tag_list.dart';
import 'package:flutter/material.dart';

/// The example's looks, shared by its pages (docs/instructions/examples.md, "Liquid Glass first, a flat switch, and
/// the tab bar gradient").

/// The one glass / flat switch of the example: true (Liquid Glass) at launch.
final ValueNotifier<bool> cylGlass = ValueNotifier<bool>(true);

/// The gradient behind the tab bar and the tag lists, from its start to its end colour. Source: "Background Color" and
/// "Foreground Color" of the profile the running iTerm2 used on the owner's Mac (read by the macOS session,
/// 2026-11-30, sRGB, the same in light and dark).
const List<String> cylGradientColors = ['#00033F', '#00FFBC'];

/// Where the two colours sit down the window: the upper part stays the dark start colour, so that white text is
/// readable on it, and the end colour is reached at the bottom, behind the tab bar.
const List<double> cylGradientStops = [0.35, 1];

/// The Flutter side of the gradient (behind the tab bar and everything the native lists do not cover).
final LinearGradient cylPageGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [for (final c in cylGradientColors) Color(0xFF000000 | int.parse(c.substring(1), radix: 16))],
  stops: cylGradientStops,
);

/// The native side (read by the Android wrapper): the same gradient over the whole window, so the two layers meet
/// without a seam.
const Map<String, Object?> cylGlassBackdrop = {
  'colors': cylGradientColors,
  'stops': cylGradientStops,
  'spansWindow': true,
};

/// The style of a tag list in one of the two looks. Both looks set the same keys: a new style is merged into the
/// current one by the native list, so a key left out would keep the other look's value.
Map<String, Object?> cylTagStyle(bool glass, {required double cornerRadius, required String foldColor}) {
  final look = glass ? 'liquidGlass' : 'flat';
  return {
    'backgroundStyle': look,
    'backgroundColor': '#00000000',
    'sectionStyle': 'insetGrouped',
    // Section titles sit on the gradient: white in light and dark mode (the default follows the system, black in
    // light mode). The fold control takes [foldColor]: white in a header, dark when it is the last tag.
    'headerTextColor': '#FFFFFF',
    'foldControlColor': foldColor,
    'sectionBackgroundStyle': look,
    // The section card: a faint white, so the gradient shows through.
    'sectionBackgroundColor': '#FFFFFF26',
    // Tags keep a light fill in both looks (a tint on glass), so dark titles and black icons are readable on the
    // dark end of the gradient.
    'normal': {
      'cornerRadius': cornerRadius,
      'backgroundColor': glass ? '#FFFFFFCC' : '#FFFFFF',
      'textColor': '#1C1C1E',
      'borderColor': '#D1D1D6',
      'borderWidth': glass ? 0 : 1,
    },
    'selected': {
      'cornerRadius': cornerRadius,
      'backgroundColor': '#E6F8F5',
      'textColor': '#0F7A68',
      'borderColor': '#2AB9A0',
      'borderWidth': glass ? 0 : 1,
    },
  };
}

/// A [CylTagListView] in the example's current look: [configuration] plus the gradient backdrop and the style of
/// [cylGlass]. A change of the switch restyles the native list in place, so its selection stays.
class CylStyledTagList extends StatefulWidget {
  const CylStyledTagList({
    super.key,
    required this.configuration,
    required this.cornerRadius,
    this.foldColor = '#FFFFFF',
    this.controller,
    this.onTap,
    this.onSelectionChanged,
    this.onContentHeightChanged,
  });

  /// The list's configuration; its `style` holds only what both looks share (item height, image size).
  final Map<String, Object?> configuration;
  final double cornerRadius;
  final String foldColor;
  final CylTagListController? controller;
  final ValueChanged<CylTagTap>? onTap;
  final ValueChanged<List<CylTagTap>>? onSelectionChanged;
  final ValueChanged<double>? onContentHeightChanged;

  @override
  State<CylStyledTagList> createState() => _CylStyledTagListState();
}

class _CylStyledTagListState extends State<CylStyledTagList> {
  late final CylTagListController _controller = widget.controller ?? CylTagListController();

  Map<String, Object?> get _style => {
        ...?(widget.configuration['style'] as Map<String, Object?>?),
        ...cylTagStyle(cylGlass.value, cornerRadius: widget.cornerRadius, foldColor: widget.foldColor),
      };

  void _restyle() {
    _controller.applyConfiguration({'style': _style});
  }

  @override
  void initState() {
    super.initState();
    cylGlass.addListener(_restyle);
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
        'backdrop': cylGlassBackdrop,
        'style': _style,
      },
      controller: _controller,
      onTap: widget.onTap,
      onSelectionChanged: widget.onSelectionChanged,
      onContentHeightChanged: widget.onContentHeightChanged,
    );
  }
}
