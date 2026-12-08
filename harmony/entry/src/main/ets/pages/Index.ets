import {
  CYL_BAR_INSET_KEY, CYL_GESTURE_BAR_KEY, CYL_GLASS_KEY, CYLExampleBackdrop
} from '../demos/CYLExampleLook';
import { CYLPlusButton, CYLPlusButtonPageIndex, CYLTabBarController, CYLTabBarItemAttributes, CYLTabBarStyleType }
  from 'cyl-tab-bar-controller';
import { CYLFilterBaseController } from 'cyl-collection-view-classify-menu';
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
/** The plus button's place among the five TABS; the other four are the bar's items, in order. */
const PLUS_SLOT: number = 2;
const ITEM_TABS: RootTab[] = TABS.filter((tab: RootTab, index: number) => index !== PLUS_SLOT);
/** The Liquid Glass capsule's height and its least distances, vp (cyltabbar's CYLLiquidGlassTokens: 61, 21, 4). */
const CAPSULE_HEIGHT: number = 61;
const CAPSULE_BOTTOM: number = 21;
const CAPSULE_LEAST_BOTTOM: number = 4;

/** The bar's items: each identifier is its title key, so a test finds the button as `cyl-tab-<title>`. */
function barItems(): CYLTabBarItemAttributes[] {
  return ITEM_TABS.map((tab: RootTab): CYLTabBarItemAttributes => {
    return {
      title: CYLExampleLocalizedString(tab.title),
      image: tab.image,
      selectedImage: tab.selectedImage,
      identifier: tab.title,
      // The images carry their own colors; tinting them whole loses the glyph inside the filled magnifier circle.
      iconRenderingMode: 'original'
    };
  });
}

@Entry
@Component
struct Index {
  /** The selected item, or CYLPlusButtonPageIndex for the plus button's page. */
  @State tab: number = 0;
  @StorageProp(CYL_GLASS_KEY) @Watch('applyBarInset') glass: boolean = true;
  @StorageProp(CYL_GESTURE_BAR_KEY) @Watch('applyBarInset') gestureBar: number = 0;
  /** A launch route set by EntryAbility.onNewWant (a relaunch while the app runs); see `open`. */
  @StorageProp('cylLaunchScreen') @Watch('launchScreenChanged') launchScreen: string = '';
  private stack: NavPathStack = CYLDemoNav.stack;
  private items: CYLTabBarItemAttributes[] = barItems();
  /** The plus button (CYLExamplePlusButton): an image only, with a page of its own. */
  private plus: CYLPlusButton = {
    image: TABS[PLUS_SLOT].image,
    selectedImage: TABS[PLUS_SLOT].selectedImage,
    index: PLUS_SLOT,
    imageSize: 36,
    identifier: 'plus',
    selectable: true
  };

  /** What the floating capsule covers, from the screen's bottom edge; the flat bar sits below the pages. */
  applyBarInset(): void {
    const inset = this.glass ?
      CAPSULE_HEIGHT + Math.max(CAPSULE_LEAST_BOTTOM, CAPSULE_BOTTOM - this.gestureBar) + this.gestureBar : 0;
    AppStorage.setOrCreate<number>(CYL_BAR_INSET_KEY, inset);
  }

  /**
   * Opens a launch route: a root tab's route selects that tab (pushing it opened nothing, so screenshots.sh's
   * animations shots showed the first tab); any other route is pushed.
   */
  private open(screen: string): void {
    // Not the plus button's page: it opens on top (Q1), as the push does.
    const index = ITEM_TABS.findIndex((t: RootTab) => t.route === screen);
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
    this.applyBarInset();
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
      ForEach([this.glass], () => {
        routeBuilder(route).builder(new Object())
      }, (glass: boolean) => `${glass}`)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  page(index: number) {
    this.rootPage(index === CYLPlusButtonPageIndex ? TABS[PLUS_SLOT].route : ITEM_TABS[index].route)
  }

  build() {
    Navigation(this.stack) {
      Stack() {
        CYLExampleBackdrop()
        CYLTabBarController({
          tabBarItemsAttributes: this.items,
          plusButton: this.plus,
          selectedIndex: $tab,
          tabBarStyleType: this.glass ? CYLTabBarStyleType.LiquidGlass : CYLTabBarStyleType.FlatDesign,
          tintColor: '#007AFF',
          unselectedColor: '#8E8E93',
          pageBuilder: (index: number, identifier: string) => {
            this.page(index)
          }
        })
      }
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .hideToolBar(true)
    .navDestination(this.destination)
  }
}
