/**
 * A page that exists only to check API parity rows on a device (screenshots and `entry/src/ohosTest` UI tests), not part
 * of the example's tours: it is reachable only through the `cylScreen` launch option, never from the tab bar or a list.
 *
 * The rows it shows:
 * - `CYLMenuDataSource.menuKeepsImageSizeForItem(at:)`, `CYLTag.keepsImageSize`, `CYLTagItemKey.keepsImageSize`: the
 *   icon at the image's own size, beside the same image at the style's `imageSize`;
 * - `CYLTagBadgePlacement`, `CYLMenuStyle.badgePlacement`: a badge on the corner of the icon and a badge inline after
 *   the title (and the fallback to the corner of a tag without a title);
 * - `CYLClassifyMenuViewController.scrollViewDidScroll(_:)`: only the headers and cells near the screen have views while
 *   the menu scrolls in its own scroller.
 *
 * `hdc shell aa start -b com.cyl.classifymenu.example -a EntryAbility --ps cylScreen CYLParityCheckViewController`
 * opens the tags part; `--ps cylScreenParam '{"part":"menu"}'` the menu part (`{"part":"tags"}` is the default).
 */
import {
  CYLClassifyMenuView, CYLClassifyMenuViewController, CYLImage, CYLIndexPath, CYLMenuDataSource, CYLMenuStyle, CYLSize,
  CYLTagBadgePlacement, CYLTagListState, CYLTagListView
} from 'cyl-collection-view-classify-menu';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CYLDemoBar } from '../DemoNav';

// NOLOCALIZE-BEGIN: a verification page, in English so that a screenshot explains itself.
const KEEPS_SECTION: number = 0;
const BADGE_SECTION: number = 1;
const KEEPS_TITLE: string = 'Same image';
const BADGE_VALUE: string = '8';
const BADGE_TITLES: string[] = ['Corner + icon', 'Inline + icon', 'Inline, no icon', '', ''];
const MENU_SECTIONS: number = 12;
const MENU_TAGS: number = 40;
const LOG_TAG: string = 'CYLParity';
// NOLOCALIZE-END
const HOME_IMAGE: Resource = $r('app.media.b_home_normal');
const ICON_SIDE: number = 16;
/** The badge section's items that use the inline placement: inline with icon, inline without icon, inline without title. */
const INLINE_ITEMS: number[] = [1, 2, 3];
const NO_ICON_ITEM: number = 2;

/** The launch parameter `{"part": "tags" | "menu"}`; "tags" without one. */
function partOf(param: Object | undefined): string {
  const part = param === undefined ? undefined : (param as Record<string, Object>)['part'];
  return part === 'menu' ? 'menu' : 'tags';
}

class CYLParityTagsSource implements CYLMenuDataSource {
  private readonly inlineStyle: CYLMenuStyle;

  constructor(inlineStyle: CYLMenuStyle) {
    this.inlineStyle = inlineStyle;
  }

  numberOfSectionsInMenu = (): number => 2;
  menuNumberOfItemsInSection = (section: number): number => section === KEEPS_SECTION ? 2 : BADGE_TITLES.length;
  // NOLOCALIZE-BEGIN
  menuTitleForSection = (section: number): string => section === KEEPS_SECTION ? 'keepsImageSize' : 'badgePlacement';
  // NOLOCALIZE-END
  menuTitleForItem = (indexPath: CYLIndexPath): string =>
    indexPath.section === KEEPS_SECTION ? KEEPS_TITLE : BADGE_TITLES[indexPath.item];
  menuImageForItem = (indexPath: CYLIndexPath): CYLImage | undefined =>
    indexPath.section === BADGE_SECTION && indexPath.item === NO_ICON_ITEM ? undefined : HOME_IMAGE;
  /** The second tag of the first section keeps the image's own size (66 px, about 22 vp). */
  menuKeepsImageSizeForItem = (indexPath: CYLIndexPath): boolean => indexPath.section === KEEPS_SECTION && indexPath.item === 1;
  menuBadgeValueForItem = (indexPath: CYLIndexPath): string | undefined =>
    indexPath.section === BADGE_SECTION ? BADGE_VALUE : undefined;
  menuStyleForItem = (indexPath: CYLIndexPath): CYLMenuStyle | undefined =>
    indexPath.section === BADGE_SECTION && INLINE_ITEMS.includes(indexPath.item) ? this.inlineStyle : undefined;
}

class CYLParityMenuSource implements CYLMenuDataSource {
  numberOfSectionsInMenu = (): number => MENU_SECTIONS;
  menuNumberOfItemsInSection = (section: number): number => MENU_TAGS;
  menuTitleForSection = (section: number): string => `Section ${section}`;
  menuTitleForItem = (indexPath: CYLIndexPath): string => `Tag ${indexPath.section}-${indexPath.item}`;
}

@Component
export struct CYLParityCheckPage {
  param: Object = new Object();
  private list: CYLTagListState = new CYLTagListState();
  private menu: CYLClassifyMenuViewController = new CYLClassifyMenuViewController();
  private part: string = 'tags';
  @State private counter: string = '';

  aboutToAppear(): void {
    this.part = partOf(this.param);
    if (this.part === 'menu') {
      this.menu.menuDataSource = new CYLParityMenuSource();
      // Every section unfolded.
      this.menu.defaultVisibleRows = MENU_SECTIONS * MENU_TAGS;
      this.menu.windowDidChange = () => this.updateCounter();
      this.menu.reloadMenuData();
      this.updateCounter();
      return;
    }
    const style = new CYLMenuStyle();
    style.imageSize = new CYLSize(ICON_SIDE, ICON_SIDE);
    const inline = style.copy();
    inline.badgePlacement = CYLTagBadgePlacement.inline;
    this.list.style = style;
    this.list.menuDataSource = new CYLParityTagsSource(inline);
    this.list.reloadMenuData();
  }

  private updateCounter(): void {
    const text = `built ${this.menu.builtCellCount} of ${this.menu.totalCellCount} cells, ` +
      `${this.menu.builtHeaderCount} of ${this.menu.totalHeaderCount} headers`;
    if (text !== this.counter) {
      this.counter = text;
      hilog.info(0x0000, LOG_TAG, text);
    }
  }

  build() {
    Column() {
      CYLDemoBar({ title: 'Parity check', showsBack: true }) // NOLOCALIZE: a verification page
      if (this.part === 'menu') {
        Text(this.counter)
          .fontSize(12)
          .maxLines(1)
          .width('100%')
          .padding({ left: 16, right: 16, top: 4, bottom: 4 })
          .id('parityWindowCounter')
        // A fixed height below the title bar: the menu scrolls in its own scroller.
        Column() {
          CYLClassifyMenuView({ controller: this.menu })
        }
        .width('100%')
        .layoutWeight(1)
        .id('parityMenu')
      } else {
        CYLTagListView({ tagList: this.list }).layoutWeight(1).id('parityTagList')
      }
    }
    .width('100%')
    .height('100%')
    .id('CYLParityCheckViewController')
  }
}
