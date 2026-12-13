import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'main.dart' show tagPageConfiguration;

/// Issue #9 (标签太多的时候卡顿): the native tag list with many tags, for measuring from adb, the same data as the native
/// examples' many-tags screens (iOS CYLManyTagsPerformanceViewController, Android CYLManyTagsScreen): sections of 1,000 tags,
/// titles in five shapes (Chinese, English, emoji, long, mixed), a badge on every seventh.
///
/// `--dart-define=CYL_PERF_TAGS=10000` opens it at launch (the example's tabs are not shown);
/// `--dart-define=CYL_PERF_MODE=content` puts the list in a Flutter scroll view at its full content height
/// (`sizesToContent: true`, the mode the wrapper documents as "no reuse"), otherwise it fills the screen and scrolls itself.
/// When the list reports its content height, a `CYLPerf` line is printed (logcat tag `flutter`).
/// `--dart-define=CYL_PERF_ANIMATIONS=100` shows the tag page's sections (Lottie, Rive, SVGA, plain tags) repeated 100 times
/// instead, as the native examples' many-animations screens.
class ManyTagsPage extends StatefulWidget {
  const ManyTagsPage({super.key, required this.tags, required this.sizesToContent, this.animationRepeat = 0});

  final int tags;
  final bool sizesToContent;

  /// Above 0: the tag page's sections repeated this many times instead of the many plain tags.
  final int animationRepeat;

  /// `--dart-define=CYL_PERF_ANIMATIONS`, 0 when absent.
  static const int launchAnimations = int.fromEnvironment('CYL_PERF_ANIMATIONS');

  /// The tag page's sections repeated `repeat` times (titles numbered).
  static Map<String, Object?> animationsConfiguration(int repeat) {
    final page = tagPageConfiguration();
    final sections = (page['sections'] as List).cast<Map<String, Object?>>();
    return {
      ...page,
      'defaultVisibleRows': 0,
      'sections': [
        for (var round = 1; round <= repeat; round++)
          for (final section in sections) {...section, 'title': '${section['title']} · $round'},
      ],
    };
  }

  /// The tag count of `--dart-define=CYL_PERF_TAGS`, 0 when absent.
  static const int launchTags = int.fromEnvironment('CYL_PERF_TAGS');

  /// `--dart-define=CYL_PERF_MODE=content`.
  static const bool launchSizesToContent = String.fromEnvironment('CYL_PERF_MODE') == 'content';

  /// The configuration (the keys of `CYLTagListViewConfiguration`: sections, title, items, badgeValue): `tags` tags in sections of 1,000.
  static Map<String, Object?> configuration(int tags) {
    const perSection = 1000;
    final sections = (tags / perSection).ceil().clamp(1, 1 << 20);
    return {
      'sections': [
        for (var section = 0; section < sections; section++)
          {
            // NOLOCALIZE-BEGIN: sample data, the same as the native examples.
            'title': '分组 $section', // NOLOCALIZE: sample data
            'items': [
              for (var item = 0; item < perSection && section * perSection + item < tags; item++)
                {
                  'title': _title(section * perSection + item),
                  if ((section * perSection + item) % 7 == 0) 'badgeValue': '${item % 100}',
                },
            ],
            // NOLOCALIZE-END
          },
      ],
    };
  }

  // NOLOCALIZE-BEGIN: sample data, the same as the native examples.
  static String _title(int n) => switch (n % 5) {
        0 => '标签$n', // NOLOCALIZE: sample data
        1 => 'Tag $n',
        2 => '🍜 美食 $n', // NOLOCALIZE: sample data
        3 => '一个相当长的标签标题，用来测试宽度上限 $n', // NOLOCALIZE: sample data
        _ => '上海 Shanghai $n', // NOLOCALIZE: sample data
      };
  // NOLOCALIZE-END

  @override
  State<ManyTagsPage> createState() => _ManyTagsPageState();
}

class _ManyTagsPageState extends State<ManyTagsPage> {
  late final Map<String, Object?> _configuration = widget.animationRepeat > 0
      ? ManyTagsPage.animationsConfiguration(widget.animationRepeat)
      : ManyTagsPage.configuration(widget.tags);
  final Stopwatch _clock = Stopwatch()..start();
  bool _reported = false;

  void _contentHeightChanged(double height) {
    if (_reported) return;
    _reported = true;
    final mode = widget.sizesToContent ? 'content' : 'fill';
    final tags = widget.animationRepeat > 0 ? 'animations×${widget.animationRepeat}' : '${widget.tags}';
    debugPrint('CYLPerf platform=flutter-${defaultTargetPlatform.name} tags=$tags mode=$mode '
        'load=${_clock.elapsedMilliseconds}ms contentHeight=${height.toStringAsFixed(0)}');
  }

  @override
  Widget build(BuildContext context) {
    final list = CylTagListView(
      key: const Key('manyTagsList'),
      configuration: _configuration,
      sizesToContent: widget.sizesToContent,
      onContentHeightChanged: _contentHeightChanged,
    );
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(child: widget.sizesToContent ? SingleChildScrollView(child: list) : list),
    );
  }
}
