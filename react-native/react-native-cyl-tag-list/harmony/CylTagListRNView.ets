/*
 * CylTagListRNView.ets  (compiled in the RNOH example with hvigor assembleHap on 2026-12-18; not yet run on a device)
 * React Native for OpenHarmony: the native component `CylTagListView` (cyl-collection-view-classify-menu-react-native) as the ArkTS
 * CYLTagListView of harmony/classifymenu. Props come from the descriptor; events and the playAll command go through
 * the classes codegen-harmony generated from the component's spec.
 */
import { RNComponentContext, RNViewBase } from '@rnoh/react-native-openharmony';
import { CylTagListView } from './generated/components/CylTagListView';
import { CYLIndexPath, CYLMenuDelegate, CYLTagAnimationContentMode, CYLTagListController, CYLTagListState,
  CYLTagListView as CYLList, CYLTagTap, parseConfiguration } from 'cyl-collection-view-classify-menu';

interface SelectionItem {
  section: number;
  item: number;
  title: string;
}

@Component
export struct CylTagListRNView {
  public static readonly NAME = CylTagListView.NAME;
  ctx!: RNComponentContext;
  tag: number = 0;
  @State private ready: boolean = false;
  @State private configuration: string = '{}';
  @State private speed: number = 1;
  @State private loops: boolean = false;
  private controller: CYLTagListController = new CYLTagListController();
  /** The list's state: its delegate reports the long press, the delete and the fold change to JavaScript. */
  private tagList: CYLTagListState = new CYLTagListState();
  private eventEmitter: CylTagListView.EventEmitter | undefined = undefined;
  private cleanUps: (() => void)[] = [];

  aboutToAppear() {
    this.eventEmitter = new CylTagListView.EventEmitter(this.ctx.rnInstance, this.tag);
    this.onDescriptorChange(this.ctx.descriptorRegistry.getDescriptor<CylTagListView.Descriptor>(this.tag));
    this.cleanUps.push(this.ctx.descriptorRegistry.subscribeToDescriptorChanges(this.tag, (descriptor) => {
      this.onDescriptorChange(descriptor as CylTagListView.Descriptor);
    }));
    // The events the spec declares besides tap, selection and height (`onTagLongPress`, `onTagDelete`, `onExpandedChange`),
    // with the payload keys of the Android component (TagEvent, PositionEvent, ExpansionEvent).
    const delegate: CYLMenuDelegate = {
      menuDidLongPressItem: (menu: Object, indexPath: CYLIndexPath): void => {
        this.eventEmitter?.emit('tagLongPress',
          { section: indexPath.section, item: indexPath.item, title: this.titleAt(indexPath) });
      },
      menuDidDeleteItem: (menu: Object, indexPath: CYLIndexPath): void => {
        this.eventEmitter?.emit('tagDelete', { section: indexPath.section, item: indexPath.item });
      },
      menuDidChangeExpanded: (menu: Object, expanded: boolean, section: number): void => {
        this.eventEmitter?.emit('expandedChange', { section: section, expanded: expanded });
      }
    };
    this.tagList.menuDelegate = delegate;
    const commands = new CylTagListView.CommandReceiver(this.ctx.componentCommandReceiver, this.tag);
    this.cleanUps.push(commands.subscribe('playAll', () => this.controller.playAll()));
  }

  aboutToDisappear() {
    this.cleanUps.forEach((cleanUp) => cleanUp());
    // A late core callback must not emit on the emitter of a removed view.
    this.tagList.menuDelegate = undefined;
    this.eventEmitter = undefined;
  }

  // The descriptor's raw props (the generated props selector returned them empty on RNOH 0.86.1).
  private onDescriptorChange(descriptor: CylTagListView.Descriptor | undefined) {
    const raw = descriptor?.rawProps;
    if (raw === undefined) {
      return;
    }
    this.configuration = raw.configuration ?? '{}';
    // 0 keeps each animation's own speed (the spec's default).
    this.speed = (raw.animationSpeed ?? 0) > 0 ? raw.animationSpeed! : 1;
    this.loops = raw.animationLoops ?? false;
    // The core adds this room below the content while scrolling is on (iOS and Android: `bottomOverlayInset`).
    this.tagList.bottomOverlayInset = raw.bottomOverlayInset ?? 0;
    // 'aspectFit', 'aspectFill' or 'scaleToFill'; unset keeps the native default (same as the Flutter plugin).
    // codegen-harmony 0.86.1 types the prop as `animationContentMode?: string`.
    const mode: string | undefined = raw.animationContentMode;
    this.tagList.hostContentMode = mode !== undefined ? CYLTagAnimationContentMode.named(mode) : undefined;
    this.ready = true;
  }

  private titleAt(p: CYLIndexPath): string {
    return this.tagList.menuDataSource?.menuTitleForItem(p) ??
      parseConfiguration(this.configuration).sections[p.section]?.items[p.item]?.title ?? '';
  }

  private sendSelection(selected: CYLIndexPath[]) {
    const sections = parseConfiguration(this.configuration).sections;
    const items: SelectionItem[] = selected.map((p: CYLIndexPath): SelectionItem => ({
      section: p.section,
      item: p.item,
      title: sections[p.section]?.items[p.item]?.title ?? ''
    }));
    this.eventEmitter?.emit('selectionChange', { itemsJSON: JSON.stringify(items) });
  }

  build() {
    RNViewBase({ ctx: this.ctx, tag: this.tag }) {
      if (this.ready) {
        // The list scrolls itself, in the room of the view: inside an outer Scroll it made every tag's view and saw no
        // scroll, so icons neither paused nor deferred. UNVERIFIED (static, not run on a device): it assumes the core
        // list's unsized Scroll fills this 100% Stack, and a host that sizes the view from contentHeightChange inside its
        // own ScrollView sees no list scroll (a documented limit; harmony/README.md "Scrolling and height").
        Stack({ alignContent: Alignment.Top }) {
          CYLList({
            configuration: this.configuration,
            tagList: this.tagList,
            animationSpeed: this.speed,
            animationLoops: this.loops,
            controller: this.controller,
            onTagTap: (tap: CYLTagTap): void => {
              this.eventEmitter?.emit('tagTap', { section: tap.section, item: tap.item, title: tap.title });
            },
            onSelectionChange: (selected: CYLIndexPath[]): void => {
              this.sendSelection(selected);
            },
            onContentHeightChange: (height: number): void => {
              this.eventEmitter?.emit('contentHeightChange', { height: height });
            }
          })
        }
        .width('100%')
        .height('100%')
      }
    }
  }
}
