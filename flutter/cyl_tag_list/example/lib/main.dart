import 'package:cyl_tag_list/cyl_tag_list.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cyltabbar/flutter_cyltabbar.dart';

import 'strings.dart';

import 'classify_menu_page.dart';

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
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2AB9A0), useMaterial3: true),
      home: HomePage(initialTab: initialTab),
    );
  }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: const [TagListPage(), ClassifyMenuPage()]),
      // Examples use CYLTabBarController's tab bar, never a system one (docs/instructions/examples.md, Tab bars).
      bottomNavigationBar: _hasCylTabBar ? _cylTabBar() : _ohosMaterialTabBar(),
    );
  }

  static bool get _hasCylTabBar =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  /// CYLTabBarController's native tab bar (flutter_cyltabbar) on iOS and Android, with the example's Lottie tab icons.
  Widget _cylTabBar() {
    // The same Flutter asset, as each native library reads it: a path in the iOS app bundle, an Android asset URL.
    String lottiePath(String name) => defaultTargetPlatform == TargetPlatform.iOS
        ? 'Frameworks/App.framework/flutter_assets/assets/$name.json'
        : 'file:///android_asset/flutter_assets/assets/$name.json';
    CYLTabBarItem item(String title, String lottie) => CYLTabBarItem(
          title: title,
          identifier: lottie,
          attributes: {'CYLTabBarLottieFilePath': lottiePath(lottie)},
        );
    return CYLTabBar(
      items: [item(cylString('动效图标'), 'tab_home_animate'), item(cylString('菜单'), 'tab_search_animate')],
      selectedIndex: _index,
      onTabSelect: (index, _) {
        if (index >= 0) setState(() => _index = index);
      },
    );
  }

  /// A recorded exception, HarmonyOS only: flutter_cyltabbar has no HarmonyOS platform yet (CYLTabBarController), so
  /// there is no CYLTabBar to show there. Remove this once the plugin supports it.
  Widget _ohosMaterialTabBar() => NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.animation), label: cylString('动效图标')),
          NavigationDestination(icon: const Icon(Icons.category_outlined), label: cylString('菜单')),
        ],
      );
}

/// A tag list from one configuration map, and the playback controls of docs/example-demo-rules.md: Play all, a speed
/// slider (0.25x to 4x) and a loop switch, which combine and act at once.
class TagListPage extends StatefulWidget {
  const TagListPage({super.key});

  @override
  State<TagListPage> createState() => _TagListPageState();
}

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
      'style': {
        'backgroundStyle': 'liquidGlass',
        'itemHeight': 36,
        'imageSize': '{18, 18}',
        'normal': {'cornerRadius': 0, 'borderColor': '#D1D1D6', 'borderWidth': 1},
        'selected': {'cornerRadius': 0, 'backgroundColor': '#E6F8F5', 'textColor': '#2AB9A0', 'borderColor': '#2AB9A0'},
      },
      'sections': [
        {
          'title': 'Lottie · pod CYLTabBarController/Lottie',
          'items': [
            animated('Home', 'tab_home_animate.json'),
            animated('Messages', 'tab_message_animate.json'),
            animated('Search', 'tab_search_animate.json'),
            animated('Me', 'tab_me_animate.json'),
          ],
        },
        {
          'title': 'Rive · pod CYLTabBarController/Rive',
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
          'title': 'SVGA · pod CYLAnimatedItem/SVGA',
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
    return Scaffold(
      appBar: AppBar(title: Text(cylString('动效图标'))),
      body: SafeArea(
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
                          child: Slider(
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
                  Row(
                    children: [
                      Expanded(child: Text(cylString('循环播放'))),
                      Switch(
                        value: _loops,
                        onChanged: (value) {
                          setState(() => _loops = value);
                          _controller.setLoops(value);
                          if (value) _controller.playAll();
                        },
                      ),
                      const SizedBox(width: 8),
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
              child: CylTagListView(
                configuration: _configuration(),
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
