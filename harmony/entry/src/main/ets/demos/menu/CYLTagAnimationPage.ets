import { CYL_BAR_INSET_KEY } from '../CYLExampleLook';
import { cylLook } from '../CYLExampleLook';
import { cylFormat } from '../samples/SampleSupport';
import { CYLExampleLocalizedString } from '../../data/CYLExampleLocalization';
import { CYLColor, CYLUIContext } from 'cyl-collection-view-classify-menu';
/**
 * `CYLTagAnimationDemoViewController` (动效图标): the animations and images of CYLTabBarController's examples, one
 * section per library, created from a dictionary (map) configuration; a tap plays the tag's icon. The playback
 * controls of docs/example-demo-rules.md: Play all (全部播放), a speed slider (0.25x to 4x, steps of 0.25, the value next
 * to it) and a loop switch (循环播放); they combine and act at once, also on icons that are playing.
 *
 * HarmonyOS: each tag's icon is CYLTabBarController's CYLAnimatedItemView; the library depends on no animation
 * library, and the example registers the engines it bundles and their views (animation/CYLExampleAnimationViews.ets,
 * called from EntryAbility), picked by the file's extension: Lottie (@ohos/lottie), PAG (@tencent/libpag), Rive
 * (@ohos/rive), SVGA (decoded by the example), GIF (frames decoded by ImageKit). The files are rawfiles (pag/, rive/,
 * svga/, gif/); every Rive scene has an SVGA twin (svga, svga-dark), with the same Rive
 * options and PAG resting progress as iOS. Rive has no playback speed on HarmonyOS (CYLTabBarController's
 * `CYLRiveAnimationBuilder`, driven through CYLAnimatedItemView's own props).
 */
import {
  CYLConfiguration, CYLImage, CYLIndexPath, CYLMenuDataSource, CYLMenuStyle,
  CYLTagListController, CYLTagListState, CYLTagListView
} from 'cyl-collection-view-classify-menu';
import { CYLDemoBar } from '../DemoNav';
import { CYLSystemColor } from './MenuSupport';

export const SPEED_MIN: number = 0.25;
export const SPEED_MAX: number = 4;
export const SPEED_STEP: number = 0.25;

/** Section identifiers, one per library, in order. */
export const ANIMATION_SECTION_IDENTIFIERS: string[] =
  ['lottie', 'lottie-images', 'lottie-green', 'pag', 'rive', 'rive-icons', 'svga', 'svga-dark', 'gif', 'images'];

/** The configuration (map) the tag list is created with (rawfile menu/animation-demo.json; Lottie files are rawfiles). */
const CONFIGURATION_PATH: string = 'menu/animation-demo.json';

/** Images by "section-item": the Lottie placeholders and the static tab images (resources need $r). */
const IMAGES: Map<string, CYLImage> = new Map<string, CYLImage>([
  ['1-0', $r('app.media.b_gray_tabbar_home_placeholder')],
  ['1-1', $r('app.media.b_gray_tabbar_message_placeholder')],
  ['1-2', $r('app.media.b_gray_tabbar_me_placeholder')],
  ['9-0', $r('app.media.b_home_normal')],
  ['9-1', $r('app.media.b_fishpond_normal')],
  ['9-2', $r('app.media.b_post_normal')],
  ['9-3', $r('app.media.b_message_normal')],
  ['9-4', $r('app.media.b_account_normal')]
]);

const SELECTED_IMAGES: Map<string, CYLImage> = new Map<string, CYLImage>([
  ['9-0', $r('app.media.b_home_highlight')],
  ['9-1', $r('app.media.b_fishpond_highlight')],
  ['9-2', $r('app.media.b_post_highlight')],
  ['9-3', $r('app.media.b_message_highlight')],
  ['9-4', $r('app.media.b_account_highlight')]
]);

function pathKey(p: CYLIndexPath): string {
  return `${p.section}-${p.item}`;
}

/** The configuration's data source with the images of IMAGES and SELECTED_IMAGES. */
class CYLAnimationDemoSource implements CYLMenuDataSource {
  private base: CYLMenuDataSource;
  menuImageForItem?: (indexPath: CYLIndexPath) => CYLImage | undefined;
  menuSelectedImageForItem?: (indexPath: CYLIndexPath) => CYLImage | undefined;
  menuAnimationURLForItem?: (indexPath: CYLIndexPath) => string | undefined;
  menuAnimationRestingProgressForItem?: (indexPath: CYLIndexPath) => number | undefined;
  menuStyleForSection?: (section: number) => CYLMenuStyle | undefined;

  constructor(base: CYLMenuDataSource) {
    this.base = base;
    this.menuImageForItem = (p: CYLIndexPath) => IMAGES.get(pathKey(p)) ?? base.menuImageForItem?.(p);
    this.menuSelectedImageForItem = (p: CYLIndexPath) => SELECTED_IMAGES.get(pathKey(p)) ?? base.menuSelectedImageForItem?.(p);
    this.menuAnimationURLForItem = (p: CYLIndexPath) => base.menuAnimationURLForItem?.(p);
    this.menuAnimationRestingProgressForItem = (p: CYLIndexPath) => base.menuAnimationRestingProgressForItem?.(p);
    this.menuStyleForSection = (s: number) => base.menuStyleForSection?.(s);
  }

  numberOfSectionsInMenu(): number {
    return this.base.numberOfSectionsInMenu();
  }

  menuNumberOfItemsInSection(section: number): number {
    return this.base.menuNumberOfItemsInSection(section);
  }

  menuTitleForSection(section: number): string {
    // Also the example's strings: two section titles of animation-demo.json ("Lottie（绿色主题）", …) are only there,
    // so they stayed Chinese in English.
    return CYLExampleLocalizedString(this.base.menuTitleForSection(section));
  }

  menuTitleForItem(indexPath: CYLIndexPath): string {
    // The tag titles too (首页, 消息, …): they are in the example's strings, not the core's.
    return CYLExampleLocalizedString(this.base.menuTitleForItem(indexPath));
  }
}

/** The tag list of the screen, from CONFIGURATION. */
export function animationDemoTagList(context: Context): CYLTagListState {
  const configuration: CYLConfiguration = CYLTagListState.configurationContentsOfFile(CONFIGURATION_PATH, context);
  const tagList = CYLTagListState.withConfiguration(configuration);
  const base = tagList.configurationDataSource;
  if (base !== undefined) {
    const selection = tagList.selectedIndexPaths;
    tagList.menuDataSource = new CYLAnimationDemoSource(base);
    tagList.reloadMenuData();
    tagList.selectedIndexPaths = selection;
  }
  // Clear, so the page background (light or dark) shows through: the list's white stayed white in dark mode.
  const style = cylLook(tagList.style.copy());
  style.backgroundColor = CYLColor.CLEAR;
  tagList.style = style;
  return tagList;
}

/** The speed of the slider: a multiple of SPEED_STEP within SPEED_MIN...SPEED_MAX. */
export function clampedSpeed(value: number): number {
  return Math.min(Math.max(Math.round(value / SPEED_STEP) * SPEED_STEP, SPEED_MIN), SPEED_MAX);
}

/**
 * UNVERIFIED (2026-12-06, written statically on Linux, not built)
 * [EN] AppStorage keys: the speed, the loop switch and the selected tags outlive the page when the glass switch builds it again
 *      (the style page does the same with `cylTagStyleSelection`). [CN] 倍速、循环开关和已选标签在液态玻璃开关重建页面后保留（样式页对 `cylTagStyleSelection` 做法相同）。
 */
const SPEED_KEY: string = 'cylAnimationSpeed';
const LOOPS_KEY: string = 'cylAnimationLoops';
const SELECTION_KEY: string = 'cylAnimationSelection';

@Component
export struct CYLTagAnimationPage {
  /** What the floating tab bar covers (a root page only). */
  @StorageProp(CYL_BAR_INSET_KEY) @Watch('applyBarInset') barInset: number = 0;
  /** Root of the 动效 tab: no back button. */
  showsBack: boolean = false;
  @State status: string = CYLExampleLocalizedString('动效引擎：CYLTabBarItemAnimationFactory 已链接');
  @StorageLink(SPEED_KEY) speed: number = 1;
  @StorageLink(LOOPS_KEY) loops: boolean = false;
  private tagList: CYLTagListState = animationDemoTagList(CYLUIContext.hostContext());
  private controller: CYLTagListController = new CYLTagListController();

  aboutToAppear(): void {
    this.applyBarInset();
    const saved = AppStorage.get<CYLIndexPath[]>(SELECTION_KEY);
    this.tagList.menuDelegate = {
      menuDidChangeSelectedItems: (menu: Object, indexPaths: CYLIndexPath[]) => {
        AppStorage.setOrCreate<CYLIndexPath[]>(SELECTION_KEY, indexPaths);
      },
      menuDidSelectItem: (menu: Object, indexPath: CYLIndexPath) => {
        const source = this.tagList.menuDataSource;
        const section = source?.menuTitleForSection(indexPath.section) ?? '';
        const title = source?.menuTitleForItem(indexPath) ?? '';
        this.status = cylFormat(CYLExampleLocalizedString('点击「%@」'), `${section} · ${title}`);
      }
    };
    if (saved !== undefined) {
      // UNVERIFIED (2026-12-06, written statically on Linux, not built)
      // [EN] Keep only the saved index paths that exist in the current data source (it can differ after a rebuild).
      // [CN] 只保留当前数据源中仍然存在的已保存索引路径（重建后数据源可能不同）。
      const source = this.tagList.menuDataSource;
      this.tagList.selectedIndexPaths = source === undefined ? [] : saved.filter((p: CYLIndexPath) =>
        p.section >= 0 && p.section < source.numberOfSectionsInMenu() &&
          p.item >= 0 && p.item < source.menuNumberOfItemsInSection(p.section));
    }
  }

  /** "1.5" for 1.5 (`%g`). */
  private speedValue(): string {
    return `${this.speed}`;
  }

  /** Plays every animated icon from progress 0, as 全部播放 does; with the loop switch on, they repeat. */
  playAllAnimations(): void {
    this.controller.playAll();
  }

  applyBarInset(): void {
    this.tagList.bottomOverlayInset = this.showsBack ? 0 : this.barInset;
  }

  build() {
    Column() {
      CYLDemoBar({ title: CYLExampleLocalizedString('动效图标'), showsBack: this.showsBack, followsColorMode: true })
        .zIndex(1)
      Text(this.status)
        .fontSize(13)
        // Gray in light mode, light gray in dark mode: the fixed secondary label was dim on black.
        .fontColor($r('app.color.cyl_animation_secondary_label'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 8 })
        .zIndex(1)
        .id('animationStatus')
      Column({ space: 8 }) {
        Row({ space: 10 }) {
          Text(CYLExampleLocalizedString('倍速')).fontSize(15).accessibilityLevel('no')
            .fontColor($r('app.color.cyl_animation_label')) // black, white in dark mode (resources/dark)
          Slider({ value: this.speed, min: SPEED_MIN, max: SPEED_MAX, step: SPEED_STEP })
            .layoutWeight(1)
            .id('speedSlider')
            .accessibilityText(CYLExampleLocalizedString('倍速'))
            .accessibilityDescription(cylFormat(CYLExampleLocalizedString('%@ 倍'), this.speedValue()))
            .onChange((value: number) => this.speed = clampedSpeed(value))
          Text(`${this.speedValue()}×`).fontSize(15).fontFeature('"tnum" on').textAlign(TextAlign.End)
            .fontColor($r('app.color.cyl_animation_label')) // black, white in dark mode (resources/dark)
            .id('speedValue').accessibilityLevel('no')
        }
        .width('100%')
        Row({ space: 10 }) {
          Text(CYLExampleLocalizedString('循环播放')).fontSize(15).accessibilityLevel('no')
            .fontColor($r('app.color.cyl_animation_label')) // black, white in dark mode (resources/dark)
          Blank()
          Toggle({ type: ToggleType.Switch, isOn: this.loops })
            .id('loopSwitch')
            .accessibilityText(CYLExampleLocalizedString('循环播放'))
            .onChange((isOn: boolean) => {
              this.loops = isOn;
              if (isOn) {
                this.playAllAnimations();
              }
            })
          Button() {
            Row({ space: 6 }) {
              Text('▶').fontSize(13).fontColor(Color.White)
              Text(CYLExampleLocalizedString('全部播放')).fontSize(15).fontColor(Color.White)
            }.padding({ left: 14, right: 14 })
          }
          .height(34)
          .backgroundColor(CYLSystemColor.blue)
          .accessibilityText(CYLExampleLocalizedString('全部播放'))
          .accessibilityDescription(CYLExampleLocalizedString('从头播放屏幕上的全部动效'))
          .id('playAll')
          .onClick(() => this.playAllAnimations())
        }
        .width('100%')
      }
      .padding({ left: 16, right: 16, top: 8 })
      .zIndex(1)
      CYLTagListView({
        tagList: this.tagList,
        animationSpeed: this.speed,
        animationLoops: this.loops,
        controller: this.controller
      })
        .layoutWeight(1)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .margin({ top: 4 })
        // Clipped, and below the header: scrolled tags drew over the status bar and the title.
        .clip(true)
        .zIndex(0)
        .id('animationTagList')
    }
    .width('100%')
    .height('100%')
    .id('CYLTagAnimationDemoViewController')
  }
}
