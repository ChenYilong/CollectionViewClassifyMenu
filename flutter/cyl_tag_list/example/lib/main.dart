import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
import 'package:flutter/cupertino.dart' show CupertinoButton;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cyl_tab_bar_controller/cyl_tab_bar_controller.dart';

import 'strings.dart';

import 'classify_menu_page.dart';
import 'glass_style.dart';
import 'many_tags_page.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, this.initialTab = const int.fromEnvironment('CYL_TAB')});

  /// The tab shown at launch; `--dart-define=CYL_TAB=1` opens the second one, for screenshots.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CYLTagListView',
      // Screenshots show the app, not the debug ribbon.
      debugShowCheckedModeBanner: false,
      // The system's light or dark mode; the pages are transparent over the gradient of that mode.
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      // Issue #9: `--dart-define=CYL_PERF_TAGS=10000` opens the many-tags page for measuring (many_tags_page.dart).
      home: ManyTagsPage.launchTags > 0 || ManyTagsPage.launchAnimations > 0
          ? const ManyTagsPage(
              tags: ManyTagsPage.launchTags,
              sizesToContent: ManyTagsPage.launchSizesToContent,
              animationRepeat: ManyTagsPage.launchAnimations,
            )
          : HomePage(initialTab: initialTab),
    );
  }

  /// iOS keeps its own look (the system tint, as the native example); Android keeps Material's.
  static ThemeData _theme(Brightness brightness) {
    final base = defaultTargetPlatform == TargetPlatform.iOS
        ? ThemeData(
            colorScheme: brightness == Brightness.dark
                ? const ColorScheme.dark(primary: Color(0xFF0A84FF))
                : const ColorScheme.light(primary: Color(0xFF007AFF)),
            useMaterial3: true,
          )
        : ThemeData(colorSchemeSeed: const Color(0xFF2AB9A0), brightness: brightness, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        // An app bar picks the status bar's style from its own colour, which is transparent here.
        systemOverlayStyle: _statusBarStyle(brightness),
      ),
    );
  }

  /// Dark status bar text on the light backdrop, light text on the dark one.
  static SystemUiOverlayStyle _statusBarStyle(Brightness brightness) =>
      brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
}

/// The example's screens, one bottom tab each (tab bars stay at the bottom, AGENTS.md).
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _index = widget.initialTab;

  /// The raised plus button's own page is shown (no tab is selected).
  bool _plusSelected = false;

  @override
  Widget build(BuildContext context) {
    // The gradient behind the tab bar and the tag lists, light or dark with the system.
    final brightness = Theme.of(context).brightness;
    // The status bar's text follows the backdrop too: a page without an app bar (the tag page on iOS) sets none itself.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ExampleApp._statusBarStyle(brightness),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: cylPageGradient(brightness)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Behind the transparent page and the floating tab bar.
            if (cylHasWaves) const ExcludeSemantics(child: CylWaves()),
            ValueListenableBuilder<bool>(
              valueListenable: cylGlass,
              builder: (context, glass, _) => _scaffold(glass),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scaffold(bool glass) {
    return Scaffold(
      // The page runs under the floating Liquid Glass tab bar, over the gradient.
      extendBody: _hasCylTabBar,
      body: IndexedStack(
        index: _plusSelected ? 2 : _index,
        children: const [TagListPage(), ClassifyMenuPage(), PostPage()],
      ),
      // Examples use CYLTabBarController's tab bar, never a system one (docs/instructions/examples.md, Tab bars).
      bottomNavigationBar: _hasCylTabBar ? _cylTabBar(glass) : _ohosMaterialTabBar(),
    );
  }

  static bool get _hasCylTabBar =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  /// CYLTabBarController's native tab bar (cyl_tab_bar_controller) on iOS and Android, with the tabs and the raised plus
  /// button of the React Native example: SF Symbols on iOS, the example's vector drawables on Android.
  Widget _cylTabBar(bool glass) {
    CYLTabBarImage icon(String symbol, String drawable) =>
        CYLTabBarImage.name(defaultTargetPlatform == TargetPlatform.iOS ? symbol : drawable);
    return CYLTabBar(
      styleType: glass ? 'liquidGlass' : 'flatDesign',
      // The tab icons take the bar's own light and dark tint colours; without it the black drawables stay black.
      iconRenderingMode: 'template',
      items: [
        CYLTabBarItem(
          title: cylString('标签'),
          image: icon('system:tag', 'cyl_tab_tag'),
          selectedImage: icon('system:tag.fill', 'cyl_tab_tag'),
          identifier: 'tags',
        ),
        CYLTabBarItem(
          title: cylString('分类'),
          image: icon('system:square.grid.2x2', 'cyl_tab_classify'),
          selectedImage: icon('system:square.grid.2x2.fill', 'cyl_tab_classify'),
          identifier: 'classify',
        ),
      ],
      // The raised plus button with a page of its own (CYLTabBarController's example: CYLPlusButtonSubclass).
      plusButton: CYLTabBarPlusButton(
        title: cylString('发布'),
        image: const CYLTabBarImage.asset('assets/post_normal.png'),
        selectedImage: const CYLTabBarImage.asset('assets/post_highlight.png'),
        // The tab titles' size, so the plus button's title sits on their baseline.
        titleFont: 10,
        index: 1,
        size: const Size(55, 80),
        imageSize: const Size(55, 55),
        centerYOffset: -14,
        alignsTitle: true,
        identifier: 'plus',
        pageIdentifier: 'plus',
      ),
      selectedIndex: _plusSelected ? -1 : _index,
      onTabSelect: (index, _) => setState(() {
        _plusSelected = index < 0;
        if (index >= 0) _index = index;
      }),
    );
  }

  /// A recorded exception, HarmonyOS only: cyl_tab_bar_controller has no HarmonyOS platform yet (CYLTabBarController), so
  /// there is no CYLTabBar to show there. Remove this once the plugin supports it.
  Widget _ohosMaterialTabBar() => NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.sell_outlined), label: cylString('标签')),
          NavigationDestination(icon: const Icon(Icons.grid_view), label: cylString('分类')),
        ],
      );
}

/// The raised plus button's page.
class PostPage extends StatelessWidget {
  const PostPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      key: const Key('plusPage'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(header: true, child: Text(cylString('发布'), style: text.titleLarge)),
              const SizedBox(height: 12),
              Text(cylString('加号按钮的页面'), style: text.bodyLarge),
              const SizedBox(height: 8),
              Text(cylString('凸起的加号按钮有自己的页面；点击任意标签页返回'), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tag list from one configuration map, and the playback controls of docs/example-demo-rules.md: Play all, a speed
/// slider (0.25x to 4x) and a loop switch, which combine and act at once.
class TagListPage extends StatefulWidget {
  const TagListPage({super.key});

  @override
  State<TagListPage> createState() => _TagListPageState();
}

/// The tag page's configuration (Lottie, Rive, SVGA and plain tags), for the many-animations mode of ManyTagsPage (issue #9).
Map<String, Object?> tagPageConfiguration() => _TagListPageState._configuration();

class _TagListPageState extends State<TagListPage> {
  static const double _minSpeed = 0.25;
  static const double _maxSpeed = 4;

  final CylTagListController _controller = CylTagListController();

  /// The controller of the list, for tests.
  CylTagListController get controller => _controller;
  double _speed = 1;
  bool _loops = false;
  String _lastTap = '';

  /// `--dart-define=CYL_AUTOPLAY=true` applies 2x, loop and Play all after the first frame, for screenshots.
  static const bool _autoPlay = bool.fromEnvironment('CYL_AUTOPLAY');

  @override
  void initState() {
    super.initState();
    if (_autoPlay) {
      Future<void>.delayed(const Duration(seconds: 1), () async {
        if (!mounted) return;
        setState(() {
          _speed = 2;
          _loops = true;
        });
        await _controller.setSpeed(2);
        await _controller.setLoops(true);
        await _controller.playAll();
      });
    }
  }

  static Map<String, Object?> _configuration() {
    Map<String, Object?> item(String title, [String? image]) => {'title': title, 'image': ?image};
    // Lottie files of the example's assets (CYLTabBarController's tab icons): the engine plays them.
    Map<String, Object?> animated(String title, String file) => {'title': title, 'animation': 'asset:assets/$file'};
    return {
      'selectionMode': 'multiple',
      'defaultVisibleRows': 3,
      'foldControl': {'position': 'tail', 'content': 'icon'},
      // The list's own title, icon only, as the iOS example's fold styles screen (CYLTagListKey.titleImage, titlePosition, titleStyle).
      'titleImage': 'system:heart',
      'titlePosition': 'topLeading',
      'titleStyle': {
        'normal': {'textColor': '#07C160', 'iconColor': '#07C160'},
      },
      // What the glass and the flat look share; CylStyledTagList adds the rest.
      'style': <String, Object?>{'itemHeight': 36, 'imageSize': '{18, 18}'},
      'sections': [
        {
          'title': 'Lottie · CYLAnimatedItem',
          'items': [
            animated('Home', 'tab_home_animate.json'),
            animated('Messages', 'tab_message_animate.json'),
            animated('Search', 'tab_search_animate.json'),
            animated('Me', 'tab_me_animate.json'),
          ],
        },
        {
          'title': 'Rive · CYLAnimatedItem',
          'items': [
            // Rive state machines and inputs, as on the other platforms: without them the player drives the default
            // input "active", which these files do not have, so nothing plays.
            // house.riv moves when its number input Rooms changes (Android since CYLTabBarController 3f262501).
            {...animated('Home', 'rive/house.riv'), 'animationOptions': {'stateMachine': 'State Machine 1', 'numberInput': 'Rooms', 'values': '3,4,5,6'}},
            {...animated('Done', 'rive/check.riv'), 'animationOptions': {'stateMachine': 'State Machine 1', 'triggerInput': 'Check'}},
            {
              ...animated('Menu', 'rive/menu_button.riv'),
              'animationOptions': {'stateMachine': 'State Machine', 'input': 'isOpen', 'duration': '0'},
            },
          ],
        },
        {
          // SVGA, as the iOS example's svga section: it plays once at its own speed (CYLTabBarController's SVGA player
          // has no speed or loop API yet).
          'title': 'SVGA · CYLAnimatedItem',
          'items': [
            animated('Home', 'svga/tab_home.svga'),
            animated('Search', 'svga/tab_search.svga'),
            animated('Messages', 'svga/tab_chat.svga'),
            animated('Me', 'svga/tab_profile.svga'),
          ],
        },
        {
          'title': 'Tags',
          'items': [
            // Badges: a dot, a number, and a text badge with its own colour.
            {...item('Home', 'system:house'), 'badgeValue': ''},
            {...item('Search', 'system:magnifyingglass'), 'badgeValue': '8'},
            {
              ...item('Messages', 'system:message'),
              'badgeValue': 'NEW',
              'badgeAttributes': {'color': '#007AFF'},
            },
            item('Profile', 'system:person'),
            item('Favorites', 'system:star'),
            item('Settings', 'system:gearshape'),
            item('Camera', 'system:camera'),
            item('Music', 'system:music.note'),
            item('Maps', 'system:map'),
            item('Calendar', 'system:calendar'),
          ],
        },
      ],
    };
  }

  String get _speedText => '${_speed == _speed.roundToDouble() ? _speed.toInt() : _speed}×';

  @override
  Widget build(BuildContext context) {
    // The list is the page's bottom: it runs to the screen's edge, under the tab bar the home page's `extendBody` lays
    // over it, and is told how much is covered. Never inset the bottom of such a page: a bottom SafeArea cancels
    // `extendBody` and cuts the list off at the bar's top (docs/instructions/examples.md).
    final tabBarCover = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      // No title bar on iOS, as the React Native example's tag page.
      appBar: defaultTargetPlatform == TargetPlatform.iOS ? null : AppBar(title: Text(cylString('动效图标'))),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(cylString('倍速')),
                      Expanded(
                        child: Semantics(
                          label: cylString('倍速'),
                          value: _speedText,
                          child: Slider.adaptive(
                            value: _speed,
                            min: _minSpeed,
                            max: _maxSpeed,
                            divisions: ((_maxSpeed - _minSpeed) / 0.25).round(),
                            onChanged: (value) {
                              setState(() => _speed = value);
                              _controller.setSpeed(value);
                            },
                          ),
                        ),
                      ),
                      ExcludeSemantics(child: Text(_speedText)),
                    ],
                  ),
                  MergeSemantics(
                    child: Row(
                      children: [
                        Expanded(child: Text(cylString('液态玻璃'))),
                        ValueListenableBuilder<bool>(
                          valueListenable: cylGlass,
                          builder: (context, glass, _) => Switch.adaptive(
                            key: const Key('glassSwitch'),
                            value: glass,
                            onChanged: (value) => cylGlass.value = value,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(child: Text(cylString('循环播放'))),
                      Switch.adaptive(
                        key: const Key('loopSwitch'),
                        value: _loops,
                        onChanged: (value) {
                          setState(() => _loops = value);
                          _controller.setLoops(value);
                          if (value) _controller.playAll();
                        },
                      ),
                      const SizedBox(width: 8),
                      if (defaultTargetPlatform == TargetPlatform.iOS)
                        CupertinoButton(onPressed: _controller.playAll, child: Text(cylString('全部播放')))
                      else
                        FilledButton.icon(
                          onPressed: _controller.playAll,
                          icon: const Icon(Icons.play_arrow),
                          label: Text(cylString('全部播放')),
                        ),
                    ],
                  ),
                  if (_lastTap.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text(_lastTap)),
                ],
              ),
            ),
            Expanded(
              child: CylStyledTagList(
                configuration: _configuration(),
                bottomOverlayInset: tabBarCover,
                controller: _controller,
                onTap: (tap) => setState(() => _lastTap = cylString('点击「%@」', [tap.title])),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
