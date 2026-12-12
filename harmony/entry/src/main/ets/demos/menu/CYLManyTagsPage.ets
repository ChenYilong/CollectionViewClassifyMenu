/**
 * Issue #9 (标签太多的时候卡顿): the tag list with many tags, for measuring from hdc. The same data as the other examples'
 * many-tags screens (iOS CYLManyTagsPerformanceViewController, Android CYLManyTagsScreen, Flutter many_tags_page.dart,
 * React Native ManyTagsPage.tsx): sections of 1,000 tags, titles in five shapes (Chinese, English, emoji, long, mixed), a
 * badge on every seventh.
 *
 * `hdc shell aa start -b <bundle> -a EntryAbility --ps cylScreen CYLManyTagsPerformanceViewController
 *  --ps cylScreenParam '{"tags":10000}'` opens it; `"callout":true` gives every tag a subtitle shown by a long press;
 * `{"repeat":100}` shows the 动效 tab's sections 100 times instead (the many-animations screen, as Android's
 * CYLManyAnimationsActivity `repeat` 100). When the list reports its content height, a `CYLPerf` line is logged
 * (`hdc hilog | grep CYLPerf`), and every 2 s one with the number of tags that have a view (`liveViews`) and the frames of
 * those 2 s: a frame callback asks for every frame (as Android's Choreographer meter), so `fps` is the frames drawn and
 * `hitch` the time past each 16.7 ms frame, in ms per second (Apple's hitch ratio), while flings from `uinput` scroll.
 */
import {
  CYLImage, CYLIndexPath, CYLMenuDataSource, CYLMenuStyle, CYLTagListState, CYLTagListView, CYLTagLongPressActions
} from 'cyl-collection-view-classify-menu';
import { animationDemoTagList } from './CYLTagAnimationPage';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { FrameCallback } from '@kit.ArkUI';
import { CYLDemoBar } from '../DemoNav';

const PER_SECTION: number = 1000;
const DEFAULT_TAGS: number = 10000;
const LIVE_REPORT_INTERVAL: number = 2000;

// NOLOCALIZE-BEGIN: sample data, the same as the native examples.
function manyTagsTitle(n: number): string {
  switch (n % 5) {
    case 0:
      return `标签${n}`;
    case 1:
      return `Tag ${n}`;
    case 2:
      return `🍜 美食 ${n}`;
    case 3:
      return `一个相当长的标签标题，用来测试宽度上限 ${n}`;
    default:
      return `上海 Shanghai ${n}`;
  }
}

class CYLManyTagsSource implements CYLMenuDataSource {
  private tags: number;

  constructor(tags: number) {
    this.tags = tags;
  }

  numberOfSectionsInMenu = (): number => Math.max(1, Math.ceil(this.tags / PER_SECTION));
  menuNumberOfItemsInSection = (section: number): number => Math.max(0, Math.min(PER_SECTION, this.tags - section * PER_SECTION));
  menuTitleForSection = (section: number): string => `分组 ${section}`;
  menuTitleForItem = (indexPath: CYLIndexPath): string => manyTagsTitle(indexPath.section * PER_SECTION + indexPath.item);
  /** With `callout`, every tag's subtitle (the long-press callout). */
  callout: boolean = false;
  menuSubtitleForItem = (indexPath: CYLIndexPath): string | undefined =>
    this.callout ? `${indexPath.section * PER_SECTION + indexPath.item}` : undefined;
  menuBadgeValueForItem = (indexPath: CYLIndexPath): string | undefined =>
    (indexPath.section * PER_SECTION + indexPath.item) % 7 === 0 ? `${indexPath.item % 100}` : undefined;
}
// NOLOCALIZE-END

/** The 动效 tab's sections `repeat` times (issue #9, the many-animations screen): section s shows section s % n. */
class CYLRepeatedSource implements CYLMenuDataSource {
  private base: CYLMenuDataSource;
  private count: number;
  private repeat: number;
  menuImageForItem?: (indexPath: CYLIndexPath) => CYLImage | undefined;
  menuSelectedImageForItem?: (indexPath: CYLIndexPath) => CYLImage | undefined;
  menuAnimationURLForItem?: (indexPath: CYLIndexPath) => string | undefined;
  menuAnimationRestingProgressForItem?: (indexPath: CYLIndexPath) => number | undefined;
  menuStyleForSection?: (section: number) => CYLMenuStyle | undefined;

  constructor(base: CYLMenuDataSource, repeat: number) {
    this.base = base;
    this.count = Math.max(1, base.numberOfSectionsInMenu());
    this.repeat = repeat;
    this.menuImageForItem = (p: CYLIndexPath) => base.menuImageForItem?.(this.original(p));
    this.menuSelectedImageForItem = (p: CYLIndexPath) => base.menuSelectedImageForItem?.(this.original(p));
    this.menuAnimationURLForItem = (p: CYLIndexPath) => base.menuAnimationURLForItem?.(this.original(p));
    this.menuAnimationRestingProgressForItem = (p: CYLIndexPath) =>
      base.menuAnimationRestingProgressForItem?.(this.original(p));
    this.menuStyleForSection = (section: number) => base.menuStyleForSection?.(section % this.count);
  }

  private original(p: CYLIndexPath): CYLIndexPath {
    const original: CYLIndexPath = { section: p.section % this.count, item: p.item };
    return original;
  }

  numberOfSectionsInMenu(): number {
    return this.count * this.repeat;
  }

  menuNumberOfItemsInSection(section: number): number {
    return this.base.menuNumberOfItemsInSection(section % this.count);
  }

  menuTitleForSection(section: number): string {
    return `${this.base.menuTitleForSection(section % this.count)} · ${Math.floor(section / this.count) + 1}`;
  }

  menuTitleForItem(indexPath: CYLIndexPath): string {
    return this.base.menuTitleForItem(this.original(indexPath));
  }
}

/** Counts frames: every frame asks for the next one, so a slow frame shows as a long interval. */
class CYLFrameMeter extends FrameCallback {
  private context: UIContext;
  private last: number = 0;
  frames: number = 0;
  hitchMs: number = 0;
  longestMs: number = 0;
  running: boolean = true;

  constructor(context: UIContext) {
    super();
    this.context = context;
  }

  onFrame(frameTimeInNano: number): void {
    const now = frameTimeInNano / 1e6;
    if (this.last > 0) {
      const interval = now - this.last;
      this.frames++;
      this.longestMs = Math.max(this.longestMs, interval);
      if (interval > FRAME_MS * 1.5) {
        this.hitchMs += interval - FRAME_MS;
      }
    }
    this.last = now;
    if (this.running) {
      this.context.postFrameCallback(this);
    }
  }

  /** The frames since the last call, as `fps=… hitch=…ms/s longest=…ms`, then starts counting again. */
  take(seconds: number): string {
    const line = `fps=${(this.frames / seconds).toFixed(1)} hitch=${(this.hitchMs / seconds).toFixed(1)}ms/s ` +
      `longest=${this.longestMs.toFixed(0)}ms`;
    this.frames = 0;
    this.hitchMs = 0;
    this.longestMs = 0;
    return line;
  }
}

const FRAME_MS: number = 1000 / 60;

/** The launch parameter `{"callout": true}`. */
function calloutOf(param: Object): boolean {
  return (param as Record<string, Object>)['callout'] === true;
}

/** The launch parameter `{"repeat": n}`; 0 (the many-tags screen) without one. */
function repeatOf(param: Object): number {
  const repeat = (param as Record<string, Object>)['repeat'];
  return typeof repeat === 'number' && repeat > 0 ? repeat as number : 0;
}

/** The launch parameter `{"tags": n}`; 10,000 without one. */
function tagsOf(param: Object): number {
  const tags = (param as Record<string, Object>)['tags'];
  return typeof tags === 'number' && tags > 0 ? tags as number : DEFAULT_TAGS;
}

@Component
export struct CYLManyTagsPage {
  param: Object = new Object();
  private list: CYLTagListState = new CYLTagListState();
  private tags: number = DEFAULT_TAGS;
  /** The many-animations screen: every icon plays when its tag shows and loops (iOS CYLManyAnimationsViewController). */
  private loops: boolean = false;
  private started: number = 0;
  private reported: boolean = false;
  private timer: number = -1;
  private meter?: CYLFrameMeter;

  aboutToAppear(): void {
    this.tags = tagsOf(this.param);
    const repeat = repeatOf(this.param);
    if (repeat > 0) {
      // The 动效 tab's list (its data, images and style), its sections `repeat` times.
      const demo = animationDemoTagList(this.getUIContext().getHostContext() as Context);
      this.list.style = demo.style;
      this.loops = true;
      this.list.playsAnimationsOnDisplay = true;
      if (demo.menuDataSource !== undefined) {
        const source = new CYLRepeatedSource(demo.menuDataSource, repeat);
        this.list.menuDataSource = source;
        let total = 0;
        for (let section = 0; section < source.numberOfSectionsInMenu(); section++) {
          total += source.menuNumberOfItemsInSection(section);
        }
        this.tags = total;
      }
    } else {
      const source = new CYLManyTagsSource(this.tags);
      source.callout = calloutOf(this.param);
      this.list.menuDataSource = source;
      if (source.callout) {
        this.list.longPressAction = CYLTagLongPressActions.callout;
      }
    }
    this.list.menuDelegate = {
      menuDidChangeContentHeight: (menu: Object, height: number) => {
        if (this.reported || height <= 0) {
          return;
        }
        this.reported = true;
        hilog.info(0x0000, 'CYLPerf', `CYLPerf platform=harmony tags=${this.tags} load=${Date.now() - this.started}ms ` +
          `contentHeight=${Math.round(height)} liveViews=${this.list.shownItemCount}`);
      }
    };
    const meter = new CYLFrameMeter(this.getUIContext());
    this.meter = meter;
    this.getUIContext().postFrameCallback(meter);
    this.timer = setInterval(() => {
      hilog.info(0x0000, 'CYLPerf', `CYLPerf platform=harmony tags=${this.tags} liveViews=${this.list.shownItemCount} ` +
        meter.take(LIVE_REPORT_INTERVAL / 1000));
    }, LIVE_REPORT_INTERVAL);
    this.started = Date.now();
    this.list.reloadMenuData();
  }

  aboutToDisappear(): void {
    clearInterval(this.timer);
    if (this.meter !== undefined) {
      this.meter.running = false;
    }
  }

  build() {
    Column() {
      CYLDemoBar({ title: `大量标签：滚动帧率（issue #9）`, showsBack: true }) // NOLOCALIZE: the native examples' title
      CYLTagListView({ tagList: this.list, animationLoops: this.loops }).layoutWeight(1).id('manyTagsList')
    }
    .width('100%')
    .height('100%')
    .id('CYLManyTagsPerformanceViewController')
  }
}
