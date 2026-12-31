import {
  Any,
  BinaryMessenger,
  FlutterPlugin,
  FlutterPluginBinding,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  PlatformView,
  PlatformViewFactory,
  StandardMessageCodec
} from '@ohos/flutter_ohos';
import { Params } from '@ohos/flutter_ohos/src/main/ets/plugin/platform/PlatformView';
import { common } from '@kit.AbilityKit';
import {
  CYLConfiguration, CYLIndexPath, CYLMenuDelegate, CYLTagAnimationContentMode, CYLTagListController, CYLTagListState, CYLTagListView, CYLTagTap, parseConfiguration
} from 'cyl-collection-view-classify-menu';
import { CYLAnimatedItemEngineViews, CYLAnimatedItemGIF, CYLAnimatedItemSVGA } from 'cyl-animated-item';
import { CYLAnimatedItemLottie } from 'cyl-animated-item-lottie';

const VIEW_TYPE = 'com.cyl.cyl_tag_list/view';

/**
 * Registers the platform view of `CylTagListView` (Dart) for HarmonyOS.
 */
export default class CylTagListOhosPlugin implements FlutterPlugin {
  getUniqueClassName(): string {
    return 'CylTagListOhosPlugin';
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    cylRegisterAnimationEngines();
    binding.getPlatformViewRegistry()?.registerViewFactory(VIEW_TYPE,
      new CylTagListViewFactory(binding.getBinaryMessenger()));
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
  }
}

/**
 * The engines that play the tags' icons: GIF, SVGA and Lottie; a type the app registered itself is kept. Rive and PAG
 * are left to the app: their native libraries are arm64-only. UNVERIFIED (static, not run on a device).
 */
function cylRegisterAnimationEngines(): void {
  if (!CYLAnimatedItemEngineViews.hasView('GIF')) {
    CYLAnimatedItemGIF.register();
  }
  if (!CYLAnimatedItemEngineViews.hasView('SVGA')) {
    CYLAnimatedItemSVGA.register();
  }
  if (!CYLAnimatedItemEngineViews.hasView('Lottie')) {
    CYLAnimatedItemLottie.register();
  }
}

class CylTagListViewFactory extends PlatformViewFactory {
  private messenger: BinaryMessenger;

  constructor(messenger: BinaryMessenger) {
    super(StandardMessageCodec.INSTANCE);
    this.messenger = messenger;
  }

  public create(context: common.Context, viewId: number, args: Any): PlatformView {
    // ArkTS needs explicit types here (arkts-no-any-unknown).
    const params: Map<string, Any> = args as Map<string, Any>;
    const json: string | undefined = params.get('configurationJSON') as string | undefined;
    const view = new CylTagListPlatformView(this.messenger, viewId, json ?? '{}');
    const inset: number | undefined = params.get('bottomOverlayInset') as number | undefined;
    if (typeof inset === 'number') {
      view.tagList.bottomOverlayInset = inset;
    }
    view.tagList.hostContentMode = cylContentMode(params.get('animationContentMode'));
    return view;
  }
}

/** The widget's `tagItemAnimationViewContentMode()`: a name ('aspectFit', 'aspectFill', 'scaleToFill') or null. */
function cylContentMode(value: Any): ImageFit | undefined {
  return typeof value === 'string' ? CYLTagAnimationContentMode.named(value as string) : undefined;
}

/** A value of the method channel as the core reads it: maps become plain objects, asset keys rawfile paths. */
function cylPlainValue(value: Any): Object | null {
  if (value instanceof Map) {
    return cylPlainConfiguration(value as Map<string, Any>);
  }
  if (Array.isArray(value)) {
    return (value as Any[]).map((item: Any): Object | null => cylPlainValue(item));
  }
  if (typeof value === 'string') {
    const text = value as string;
    if (text.startsWith('asset:') && !text.startsWith('asset:flutter_assets/')) {
      return `asset:flutter_assets/${text.substring('asset:'.length)}`;
    }
  }
  return value as Object | null;
}

/** The dictionary of `applyConfiguration`; keys with a null value are left out, so they keep their values. */
function cylPlainConfiguration(map: Map<string, Any>): CYLConfiguration {
  const configuration: CYLConfiguration = {};
  map.forEach((item: Any, key: string) => {
    const value = cylPlainValue(item);
    if (value !== null && value !== undefined) {
      configuration[key] = value;
    }
  });
  return configuration;
}

/**
 * One tag list: the ArkTS `CYLTagListView`, its events sent on `com.cyl.cyl_tag_list/view/<id>`
 * (`onTap`, `onSelectionChanged`, `onContentHeight`), the methods of `CylTagListController` answered.
 */
@Observed
export class CylTagListPlatformView extends PlatformView implements MethodCallHandler {
  configuration: string;
  contentHeight: number = 0;
  /** The playback controls of docs/example-demo-rules.md; null speed is the configuration's own. */
  speed: number | null = null;
  loops: boolean = false;
  controller: CYLTagListController = new CYLTagListController();
  /** The list's state: the view applies `configuration` to it, `applyConfiguration` the later changes only. */
  tagList: CYLTagListState = new CYLTagListState();
  private channel: MethodChannel;
  /** Set by `dispose()`: a core callback that is already running must not send on the closed channel. */
  private disposed: boolean = false;

  constructor(messenger: BinaryMessenger, viewId: number, configuration: string) {
    super();
    this.configuration = configuration;
    this.channel = new MethodChannel(messenger, `${VIEW_TYPE}/${viewId}`);
    this.channel.setMethodCallHandler(this);
    // The three events Dart declares besides tap, selection and height (the Android plugin's `onLongPress`, `onDelete` and
    // `onExpandedChanged`, same payload keys): the core reports them to the list's delegate.
    const delegate: CYLMenuDelegate = {
      menuDidLongPressItem: (menu: Object, indexPath: CYLIndexPath): void => this.sendLongPress(indexPath),
      menuDidDeleteItem: (menu: Object, indexPath: CYLIndexPath): void => this.sendDelete(indexPath),
      menuDidChangeExpanded: (menu: Object, expanded: boolean, section: number): void => this.sendExpanded(section, expanded)
    };
    this.tagList.menuDelegate = delegate;
  }

  getView(): WrappedBuilder<[Params]> {
    return new WrappedBuilder(cylTagListBuilder);
  }

  dispose(): void {
    this.disposed = true;
    this.channel.setMethodCallHandler(null);
    // A late core callback must not reach a disposed channel.
    this.tagList.menuDelegate = undefined;
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    switch (call.method) {
      case 'contentHeight':
        result.success(this.contentHeight);
        break;
      case 'state':
        const state = new Map<string, Object | null>();
        let tagCount = 0;
        const source = this.tagList.menuDataSource;
        if (source !== undefined) {
          for (let section = 0; section < source.numberOfSectionsInMenu(); section++) {
            tagCount += source.menuNumberOfItemsInSection(section);
          }
        } else {
          parseConfiguration(this.configuration).sections.forEach((section) => tagCount += section.items.length);
        }
        state.set('speed', this.speed);
        state.set('loops', this.loops);
        state.set('tagCount', tagCount);
        result.success(state);
        break;
      case 'applyConfiguration':
        this.tagList.applyConfiguration(cylPlainConfiguration(call.args as Map<string, Any>));
        result.success(null);
        break;
      case 'playAll':
        this.controller.playAll();
        result.success(null);
        break;
      case 'setSpeed':
        this.speed = call.args as number;
        result.success(null);
        break;
      case 'setLoops':
        this.loops = call.args as boolean;
        result.success(null);
        break;
      case 'setBottomOverlayInset':
        // The core adds this room below the content while scrolling is on (iOS and Android: `bottomOverlayInset`).
        this.tagList.bottomOverlayInset = call.args as number;
        result.success(null);
        break;
      case 'setAnimationContentMode':
        // The list's own mode, after a tag's style value (iOS and Android: the host's `tagItemAnimationViewContentMode()`).
        this.tagList.hostContentMode = cylContentMode(call.args);
        result.success(null);
        break;
      default:
        result.notImplemented();
    }
  }

  sendTap(tap: CYLTagTap): void {
    if (this.disposed) {
      return;
    }
    const map = new Map<string, Object>();
    map.set('section', tap.section);
    map.set('item', tap.item);
    map.set('title', tap.title);
    this.channel.invokeMethod('onTap', map);
  }

  /** The title of an item: the data source's, else the configuration's. */
  private titleAt(p: CYLIndexPath): string {
    return this.tagList.menuDataSource?.menuTitleForItem(p) ??
      parseConfiguration(this.configuration).sections[p.section]?.items[p.item]?.title ?? '';
  }

  sendLongPress(p: CYLIndexPath): void {
    if (this.disposed) {
      return;
    }
    const map = new Map<string, Object>();
    map.set('section', p.section);
    map.set('item', p.item);
    map.set('title', this.titleAt(p));
    this.channel.invokeMethod('onLongPress', map);
  }

  sendDelete(p: CYLIndexPath): void {
    if (this.disposed) {
      return;
    }
    const map = new Map<string, Object>();
    map.set('section', p.section);
    map.set('item', p.item);
    this.channel.invokeMethod('onDelete', map);
  }

  sendExpanded(section: number, expanded: boolean): void {
    if (this.disposed) {
      return;
    }
    const map = new Map<string, Object>();
    map.set('section', section);
    map.set('expanded', expanded);
    this.channel.invokeMethod('onExpandedChanged', map);
  }

  sendSelection(selected: CYLIndexPath[]): void {
    if (this.disposed) {
      return;
    }
    const sections = parseConfiguration(this.configuration).sections;
    const list: Map<string, Object>[] = selected.map((p: CYLIndexPath): Map<string, Object> => {
      const map = new Map<string, Object>();
      map.set('section', p.section);
      map.set('item', p.item);
      map.set('title', this.tagList.menuDataSource?.menuTitleForItem(p) ??
        sections[p.section]?.items[p.item]?.title ?? '');
      return map;
    });
    this.channel.invokeMethod('onSelectionChanged', list);
  }

  /** `height` is the list's content; the room of `bottomOverlayInset` is left out, as on iOS and Android. */
  sendContentHeight(viewHeight: number): void {
    if (this.disposed) {
      return;
    }
    const height = Math.max(0, viewHeight - this.tagList.appliedBottomOverlayInset);
    if (Math.abs(height - this.contentHeight) < 0.5) {
      return;
    }
    this.contentHeight = height;
    this.channel.invokeMethod('onContentHeight', height);
  }
}

@Component
struct CylTagListHost {
  @ObjectLink view: CylTagListPlatformView;

  build() {
    // The root fills the platform view: Flutter draws the root's surface into the view's whole rectangle, so a root
    // only as tall as its content was stretched. The list scrolls itself in that room (inside an outer Scroll it made
    // every tag's view and saw no scroll) and reports its content's height. UNVERIFIED (static, not run on a device).
    Stack({ alignContent: Alignment.Top }) {
      CYLTagListView({
        configuration: this.view.configuration,
        tagList: this.view.tagList,
        animationSpeed: this.view.speed ?? 1,
        animationLoops: this.view.loops,
        controller: this.view.controller,
        onTagTap: (tap: CYLTagTap) => this.view.sendTap(tap),
        onSelectionChange: (selected: CYLIndexPath[]) => this.view.sendSelection(selected),
        onContentHeightChange: (height: number) => this.view.sendContentHeight(height)
      })
    }
    .width('100%')
    .height('100%')
  }
}

@Builder
function cylTagListBuilder(params: Params) {
  CylTagListHost({ view: params.platformView as CylTagListPlatformView })
}
