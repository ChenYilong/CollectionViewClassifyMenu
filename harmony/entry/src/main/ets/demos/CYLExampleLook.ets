/**
 * The example's look (docs/instructions/examples.md, "Liquid Glass first, and an animated gradient behind the tab
 * bar"): one switch between Liquid Glass and flat, and the one shared backdrop of the root tab pages, a diagonal
 * gradient of the current color mode with two waves in its lower part.
 */
import { CYLMenuStyle, CYLTagBackgroundStyle, CYLUIContext } from '@cyl/classifymenu';
import { settings } from '@kit.BasicServicesKit';
import { CYLExampleLocalizedString } from '../data/CYLExampleLocalization';

/** AppStorage keys. */
export const CYL_GLASS_KEY: string = 'cylGlass';
/** Still waves: screenshot and UI test runs (launch parameter `cylStill`). */
export const CYL_STILL_KEY: string = 'cylStill';
/** False while the app is in the background (EntryAbility). */
export const CYL_FOREGROUND_KEY: string = 'cylForeground';

/** The gradient, top left to bottom right. Source colours: #00033F and #00FFBC. */
const LIGHT_BACKDROP: [string, number][] = [['#A6FFE7', 0], ['#B8B9CA', 1]];
const DARK_BACKDROP: [string, number][] = [['#00033F', 0], ['#005B6B', 1]];
const WAVE_COLOR: string = '#00FFBC';
const LIGHT_WAVE_OPACITIES: number[] = [0.25, 0.4];
const DARK_WAVE_OPACITIES: number[] = [0.12, 0.2];
const WAVE_SEGMENTS: number = 48;
/** How far a wave is filled below its box: over the system's bottom area, to the edge of the screen. */
const WAVE_OVERHANG: number = 64;
/** The animation starts a moment after the wave is placed at its start, so both do not collapse into one frame. */
const WAVE_START_DELAY_MS: number = 50;

/** The tag background of the switch's current position. */
export function cylTagBackgroundStyle(): CYLTagBackgroundStyle {
  const glass = AppStorage.get<boolean>(CYL_GLASS_KEY) ?? true;
  return glass ? CYLTagBackgroundStyle.liquidGlass : CYLTagBackgroundStyle.flat;
}

/** What the switch changes on a tag list's style: its tags and section cards. No color is set here. */
export function cylLook(style: CYLMenuStyle): CYLMenuStyle {
  style.backgroundStyle = cylTagBackgroundStyle();
  style.sectionBackgroundStyle = cylTagBackgroundStyle();
  return style;
}

/**
 * UNVERIFIED (2026-12-06, written statically on Linux, not built)
 * [EN] Whether the animator duration scale is 0 ("remove animations"), the same signal Android's `CYLAccessibility.isReduceMotionEnabled` reads.
 *      `value` is the setting's text (`'0'`, `'0.5'`, `'1'`, ...); anything that is not a number is not "off".
 * [CN] 动画时长缩放是否为 0（“关闭动画”），与 Android 的 `CYLAccessibility.isReduceMotionEnabled` 读取的信号相同。
 *      `value` 是设置项的文本（'0'、'0.5'、'1' 等）；不是数字则视为未关闭。
 */
export function cylAnimatorScaleIsOff(value: string): boolean {
  const scale = Number.parseFloat(value);
  return !Number.isNaN(scale) && scale === 0;
}

/**
 * UNVERIFIED (2026-12-06, written statically on Linux, not built)
 * [EN] Reduce Motion for the backdrop. API 21 has no supported query for it; the only signal in the SDK is
 *      `settings.display.ANIMATOR_DURATION_SCALE`, deprecated since API 21 but not removed. It is read inside try / catch and any
 *      failure (no permission, an unknown name, no host context) means "animate", the behavior before this change.
 * [CN] 背景的“减弱动态效果”。API 21 没有受支持的查询接口；SDK 中唯一的信号是 `settings.display.ANIMATOR_DURATION_SCALE`，自 API 21
 *      起已弃用但未移除。读取放在 try / catch 内，任何失败（无权限、名称未知、没有宿主上下文）都视为“播放动画”，即本改动之前的行为。
 */
export function cylSystemReducesMotion(ui: UIContext): boolean {
  try {
    const value = settings.getValueSync(CYLUIContext.hostContext(ui), settings.display.ANIMATOR_DURATION_SCALE, '1');
    return cylAnimatorScaleIsOff(value);
  } catch (error) {
    return false;
  }
}

/**
 * One translucent wave, `y(x) = height - crest + swing * sin(2π(x / width + heading * phase))`, as in the Flutter
 * example. The path is two screens wide and only moves sideways by one screen, on the render thread: no relayout, and
 * no seam when it starts over.
 */
@Component
struct CYLWave {
  @Prop crest: number = 0;
  @Prop swing: number = 0;
  @Prop seconds: number = 8;
  /** 1 moves to the left, -1 to the right. */
  @Prop heading: number = 1;
  @StorageProp(CYL_STILL_KEY) @Watch('restart') still: boolean = false;
  @StorageProp(CYL_FOREGROUND_KEY) @Watch('restart') foreground: boolean = true;
  @State pageWidth: number = 0;
  @State shift: number = 0;

  /**
   * UNVERIFIED (2026-12-06, written statically on Linux, not built)
   * [EN] Still when asked (launch option), in the background, or when the system removes animations (read again on every restart, so
   *      coming back from the settings takes effect). [CN] 被要求静止（启动参数）、在后台、或系统关闭动画时保持静止（每次重启时重新读取，从设置返回后即生效）。
   */
  private isStill(): boolean {
    return this.still || !this.foreground || cylSystemReducesMotion(this.getUIContext());
  }

  private restart(): void {
    const start = this.heading > 0 ? 0 : -this.pageWidth;
    this.getUIContext().animateTo({ duration: 0 }, () => this.shift = start);
    if (this.isStill() || this.pageWidth <= 0) {
      return;
    }
    setTimeout(() => {
      if (this.isStill()) {
        return;
      }
      this.getUIContext().animateTo({ duration: this.seconds * 1000, curve: Curve.Linear, iterations: -1 },
        () => this.shift = this.heading > 0 ? -this.pageWidth : 0);
    }, WAVE_START_DELAY_MS);
  }

  /** The path commands, in px (Path's unit). */
  private commands(): string {
    const context = this.getUIContext();
    const width = context.vp2px(this.pageWidth);
    const swing = context.vp2px(this.swing);
    const bottom = context.vp2px(this.crest + this.swing + WAVE_OVERHANG);
    let path = `M0 ${swing}`;
    for (let step = 1; step <= WAVE_SEGMENTS * 2; step++) {
      const turns = step / WAVE_SEGMENTS;
      path += ` L${width * turns} ${swing + swing * Math.sin(2 * Math.PI * turns)}`;
    }
    return `${path} L${width * 2} ${bottom} L0 ${bottom} Z`;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.pageWidth > 0) {
        Path()
          .commands(this.commands())
          .width(this.pageWidth * 2)
          .height(this.crest + this.swing + WAVE_OVERHANG)
          .fill(WAVE_COLOR)
          .strokeWidth(0)
          .translate({ x: this.shift })
      }
    }
    .width('100%')
    .height(this.crest + this.swing) // not clipped: the fill below it reaches the edge of the screen
    .onAreaChange((previous: Area, current: Area) => {
      const width = current.width as number;
      if (width !== this.pageWidth) {
        this.pageWidth = width;
        this.restart();
      }
    })
  }
}

/** The backdrop behind a tab's page, to the edges of the screen. It follows the app's color mode. */
@Component
export struct CYLExampleBackdrop {
  /** 'dark' or 'light' (EntryAbility.syncGlassColorMode). */
  @StorageProp('cyl_colorMode') colorMode: string = 'light';

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // LTR and RTL alike: top left to bottom right.
      CYLWave({ crest: 170, swing: 22, seconds: 8, heading: 1 })
        .opacity(this.colorMode === 'dark' ? DARK_WAVE_OPACITIES[0] : LIGHT_WAVE_OPACITIES[0])
      CYLWave({ crest: 120, swing: 30, seconds: 12, heading: -1 })
        .opacity(this.colorMode === 'dark' ? DARK_WAVE_OPACITIES[1] : LIGHT_WAVE_OPACITIES[1])
    }
    .width('100%')
    .height('100%')
    .direction(Direction.Ltr)
    .linearGradient({
      direction: GradientDirection.RightBottom,
      colors: this.colorMode === 'dark' ? DARK_BACKDROP : LIGHT_BACKDROP
    })
    .hitTestBehavior(HitTestMode.None)
    .accessibilityLevel('no-hide-descendants')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .id('cylBackdrop')
  }
}

/** The one switch (源键 液态玻璃), compact, at the end of a root page's navigation bar. */
@Component
export struct CYLGlassSwitch {
  @StorageLink(CYL_GLASS_KEY) glass: boolean = true;

  build() {
    Row({ space: 4 }) {
      Text(CYLExampleLocalizedString('液态玻璃'))
        .fontSize(11)
        .maxLines(1)
        .fontColor($r('app.color.cyl_animation_label'))
        .accessibilityLevel('no')
      Toggle({ type: ToggleType.Switch, isOn: this.glass })
        .id('glassSwitch')
        .accessibilityText(CYLExampleLocalizedString('液态玻璃'))
        .onChange((isOn: boolean) => this.glass = isOn)
    }
  }
}

/**
 * The height, vp from the screen's bottom edge, that the floating Liquid Glass tab bar covers: set by pages/Index, 0 for
 * the flat bar (which sits below the pages) and on pushed pages (which have no bar).
 */
export const CYL_BAR_INSET_KEY: string = 'cylBarInset';
/** The gesture bar's height, vp: set by EntryAbility. */
export const CYL_GESTURE_BAR_KEY: string = 'cylGestureBar';
