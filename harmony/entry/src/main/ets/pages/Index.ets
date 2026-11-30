import { CYL_GLASS_KEY, CYLExampleBackdrop, CYLGlassSwitchRow } from '../demos/CYLExampleLook';
import { CYLAccessibilitySelectedModifier, CYLFilterBaseController } from '@cyl/classifymenu';
import { CYLExampleLocalizedString } from '../data/CYLExampleLocalization';
import { CYLExampleUIContext } from '../demos/samples/SampleSupport';
import { CYLDemoNav } from '../demos/DemoNav';
import { CYLLaunchOptions } from '../data/CYLLaunchOptions';
import { SHELL_ROUTES } from '../demos/shell/ShellRoutes';
import { MENU_ROUTES } from '../demos/menu/MenuRoutes';
import { SAMPLE_ROUTES } from '../demos/samples/SampleRoutes';

@Builder
function missingBuilder(param: Object) {
  Text('').fontColor('#8E8E93')
}

/** The builder of a route, from any group's map. */
function routeBuilder(name: string): WrappedBuilder<[Object]> {
  return SHELL_ROUTES.get(name) ?? MENU_ROUTES.get(name) ?? SAMPLE_ROUTES.get(name) ?? wrapBuilder(missingBuilder);
}

interface RootTab {
  title: string;
  route: string;
  image: Resource;
  selectedImage: Resource;
}

/**
 * The app's root tab bar (iOS CYLExampleAppDelegate.makeRootTabBarController): 场景一：评价筛选, 场景二：搜索分类,
 * the plus button in the middle (the filter scenarios, CYLQueryScenariosViewController), 样式 and 动效. Every tab's root
 * screen pushes onto one Navigation, whose pushed screens cover the tab bar (hidesBottomBarWhenPushed).
 */
const TABS: RootTab[] = [
  { title: '场景一：评价筛选', route: 'CYLProductViewController', image: $r('app.media.a_cart'),
    selectedImage: $r('app.media.a_cart_fill') },
  { title: '场景二：搜索分类', route: 'CYLSearchHomeViewController', image: $r('app.media.a_magnifyingglass_circle'),
    selectedImage: $r('app.media.a_magnifyingglass_circle_fill') },
  // The plus button (CYLExamplePlusButton): an image only, its title read by the screen reader.
  { title: '查询筛选', route: 'CYLQueryScenariosViewController', image: $r('app.media.a_plus_circle_fill'),
    selectedImage: $r('app.media.a_plus_circle_fill') },
  { title: '样式', route: 'CYLTagStyleDemoViewController', image: $r('app.media.a_paintbrush'),
    selectedImage: $r('app.media.a_paintbrush_fill') },
  { title: '动效', route: 'CYLTagAnimationDemoViewController', image: $r('app.media.a_sparkles'),
    selectedImage: $r('app.media.a_sparkles_selected') }
];
const PLUS_INDEX: number = 2;

@Entry
@Component
struct Index {
  @State tab: number = 0;
  @StorageProp(CYL_GLASS_KEY) glass: boolean = true;
  /** A launch route set by EntryAbility.onNewWant (a relaunch while the app runs); see `open`. */
  @StorageProp('cylLaunchScreen') @Watch('launchScreenChanged') launchScreen: string = '';
  private stack: NavPathStack = CYLDemoNav.stack;

  /**
   * Opens a launch route: a root tab's route selects that tab (pushing it opened nothing, so screenshots.sh's
   * animations shots showed the first tab); any other route is pushed.
   */
  private open(screen: string): void {
    // Not the plus tab: it opens its page on top (Q1), as the push does.
    const index = TABS.findIndex((t: RootTab, i: number) => t.route === screen && i !== 2);
    if (index >= 0) {
      this.stack.clear(false);
      this.tab = index;
      return;
    }
    setTimeout(() => CYLDemoNav.push(screen, CYLLaunchOptions.screenParam ?? new Object()), 300);
  }

  launchScreenChanged(): void {
    if (this.launchScreen !== '') {
      this.open(this.launchScreen);
      AppStorage.setOrCreate('cylLaunchScreen', '');
    }
  }

  aboutToAppear(): void {
    CYLExampleUIContext.context = this.getUIContext();
    const screen = CYLLaunchOptions.takeScreen();
    if (screen !== '') {
      this.open(screen);
    }
  }

  @Builder
  destination(name: string, param: Object) {
    NavDestination() {
      Stack() {
        CYLExampleBackdrop()
        // Built again when the switch changes: the tag lists take their style when they are made.
        ForEach([this.glass], () => {
          routeBuilder(name).builder(param)
        }, (glass: boolean) => `${glass}`)
      }
    }
    .hideTitleBar(true)
    // The system back key closes an open filter panel first (CYLMenuLinkageViewController's multiple filter), not the
    // page under it.
    .onBackPressed(() => CYLFilterBaseController.hideShowingPanelForBackPress())
  }

  @Builder
  rootPage(route: string) {
    Column() {
      Column() {
        ForEach([this.glass], () => {
          routeBuilder(route).builder(new Object())
        }, (glass: boolean) => `${glass}`)
      }
      .width('100%')
      .layoutWeight(1)
      CYLGlassSwitchRow()
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  tabBar(index: number) {
    if (index === PLUS_INDEX) {
      Column() {
        Image(TABS[index].image).width(36).height(36)
          .accessibilityLevel('no')
      }
      .justifyContent(FlexAlign.Center)
      .width('100%')
      .height('100%')
      .id('tab-plus')
      // One element read as "查询筛选" (an image-only item has no text of its own), selecting its tab on a tap.
      .accessibilityGroup(true)
      .accessibilityText(CYLExampleLocalizedString('查询筛选'))
      .onClick(() => this.tab = PLUS_INDEX)
      .accessibilityDescription(CYLExampleLocalizedString('按场景分组的筛选演示'))
    } else {
      Column({ space: 2 }) {
        Image(this.tab === index ? TABS[index].selectedImage : TABS[index].image)
          .accessibilityLevel('no')
          .width(26)
          .height(26)
          .fillColor(this.tab === index ? '#007AFF' : '#8E8E93')
        // [EN] Long titles ("场景一：评价筛选") stay inside their slot: they shrink down to 8 fp, then end with an ellipsis
        //      (UITabBarItem truncates too); before, they ran into the next tab. [CN] 长标题保持在自己的位置内：先缩小到 8 fp，再以省略号结尾。
        Text(CYLExampleLocalizedString(TABS[index].title))
          .fontSize(10)
          .maxFontSize(10)
          .minFontSize(8)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ left: 4, right: 4 }) // at least 8 vp between neighbouring titles (2 + 2 let them touch)
          .fontColor(this.tab === index ? '#007AFF' : '#8E8E93')
      }
      .justifyContent(FlexAlign.Center)
      .width('100%')
      .height('100%')
      .id(`tab-${TABS[index].title}`)
      .accessibilityGroup(true)
      .accessibilityText(CYLExampleLocalizedString(TABS[index].title))
      .attributeModifier(new CYLAccessibilitySelectedModifier(this.tab === index))
    }
  }

  build() {
    Navigation(this.stack) {
      Stack() {
        CYLExampleBackdrop()
        Tabs({ barPosition: BarPosition.End, index: this.tab }) {
          ForEach(TABS, (tab: RootTab, index: number) => {
            TabContent() {
              this.rootPage(tab.route)
            }.tabBar(this.tabBar(index))
          }, (tab: RootTab) => tab.route)
        }
        .scrollable(false)
        .animationDuration(0)
        .barHeight(56)
        .barBackgroundColor(Color.Transparent) // the backdrop shows behind the bar
        .barBackgroundBlurStyle(BlurStyle.NONE)
        .onChange((index: number) => this.tab = index)
      }
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .hideToolBar(true)
    .navDestination(this.destination)
  }
}
