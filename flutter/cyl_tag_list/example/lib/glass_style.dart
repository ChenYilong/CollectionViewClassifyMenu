import 'package:cyl_tag_list/cyl_tag_list.dart';
import 'package:flutter/material.dart';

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

/// The native side (read by the Android wrapper): the same gradient over the whole window, so the two layers meet
/// without a seam.
Map<String, Object?> cylBackdrop(Brightness brightness) => {
      'colors': cylGradientColors(brightness),
      'spansWindow': true,
    };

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
    required this.cornerRadius,
    this.controller,
    this.onTap,
    this.onSelectionChanged,
    this.onContentHeightChanged,
  });

  /// The list's configuration; its `style` holds only what both looks share (item height, image size).
  final Map<String, Object?> configuration;
  final double cornerRadius;
  final CylTagListController? controller;
  final ValueChanged<CylTagTap>? onTap;
  final ValueChanged<List<CylTagTap>>? onSelectionChanged;
  final ValueChanged<double>? onContentHeightChanged;

  @override
  State<CylStyledTagList> createState() => _CylStyledTagListState();
}

class _CylStyledTagListState extends State<CylStyledTagList> {
  late final CylTagListController _controller = widget.controller ?? CylTagListController();
  Brightness? _brightness;

  Map<String, Object?> get _style => {
        ...?(widget.configuration['style'] as Map<String, Object?>?),
        // One card per section, drawn by the library.
        'sectionStyle': 'insetGrouped',
        'normal': {'cornerRadius': widget.cornerRadius},
        'selected': {'cornerRadius': widget.cornerRadius},
        ...cylTagStyle(cylGlass.value),
      };

  void _restyle() {
    _controller.applyConfiguration({'style': _style, 'backdrop': cylBackdrop(_brightness!)});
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
    final changed = _brightness != null && _brightness != brightness;
    _brightness = brightness;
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
        'backdrop': cylBackdrop(_brightness!),
        'style': _style,
      },
      controller: _controller,
      onTap: widget.onTap,
      onSelectionChanged: widget.onSelectionChanged,
      onContentHeightChanged: widget.onContentHeightChanged,
    );
  }
}
