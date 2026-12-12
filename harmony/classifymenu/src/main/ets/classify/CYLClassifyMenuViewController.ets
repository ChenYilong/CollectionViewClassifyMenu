import { CYLUIContext } from '../core/CYLUIContext';
/**
 * iOS `CYLClassifyMenuViewController.swift`, migrated from Android `CYLClassifyMenu.kt`: a single-choice classify
 * menu: sections of tags from `menuDataSource`, each folded to `defaultVisibleRows` rows with a "more" button, an
 * optional header above and footer below the tags in one scroll view. Taps are reported to `menuDelegate`.
 * The logic lives in `CYLClassifyMenuViewController`; `CYLClassifyMenuView` renders it.
 */
import { CYLIndexPath } from '../components/CYLTagListModel';
import { CYLTagButtonMetrics } from '../components/CYLTagListState';
import { CYLTagBadgeMetrics } from '../tagviews/CYLTagBadgeMetrics';
import { CYLMenuDataSource, CYLMenuDelegate } from '../core/CYLMenuDataSource';
import { CYLMenuLocalizedString } from '../core/CYLMenuResources';
import { CYLTagMetrics } from '../core/CYLTagMetrics';
import { CYLColor, CYLControlState, CYLEdgeInsets, CYLFont, CYLImage, CYLRect, CYLSize } from '../core/CYLTypes';
import { CYLCollectionViewCell, CYLCollectionViewCellView } from './CYLCollectionViewCell';
import { CYLCollectionViewLeftAlignedLayout } from './CYLCollectionViewLeftAlignedLayout';
import { CYLFilterHeaderView, CYLFilterHeaderViewComponent, CYLFilterHeaderViewDelegate } from './CYLFilterHeaderView';
import { CYLRightImageButton } from './CYLRightImageButton';
import { CYLTagAnimationContentMode, CYLTagAnimationContentModeProviding } from '../core/CYLTagAnimationContentMode';
import { cylClassifyMenuWindowRange, cylFramesInWindow } from './CYLClassifyMenuWindow';

/** The space between the classify menu's tags, vp (iOS / Android `kTagCollectionViewCellsHorizonMargin`). */
export const kTagCollectionViewCellsHorizonMargin: number = 12;
/** The classify menu's leading inset, vp (`kTagCollectionViewToLeftMargin`). */
export const kTagCollectionViewToLeftMargin: number = 16;
/** The classify menu's top inset, vp (`kTagCollectionViewToTopMargin`). */
export const kTagCollectionViewToTopMargin: number = 12;
/** The classify menu's trailing inset, vp (`kTagCollectionViewToRightMargin`). */
export const kTagCollectionViewToRightMargin: number = 16;
/** The classify menu's bottom inset, vp (`kTagCollectionViewToBottomtMargin`, the original spelling). */
export const kTagCollectionViewToBottomtMargin: number = 10;
const CELLS_HORIZONTAL_MARGIN: number = kTagCollectionViewCellsHorizonMargin;
const CELL_HEIGHT: number = 30;
const ITEM_BUTTON_IMAGE_TO_TEXT_MARGIN: number = 5;
const COLLECTION_VIEW_TO_LEFT_MARGIN: number = kTagCollectionViewToLeftMargin;
const COLLECTION_VIEW_TO_TOP_MARGIN: number = kTagCollectionViewToTopMargin;
const COLLECTION_VIEW_TO_RIGHT_MARGIN: number = kTagCollectionViewToRightMargin;
const COLLECTION_VIEW_TO_BOTTOM_MARGIN: number = kTagCollectionViewToBottomtMargin;
const CELL_BUTTON_CENTER_TO_BORDER_MARGIN: number = 19;
/** The collection view's `contentInset.top`. */
const CONTENT_INSET_TOP: number = 15;
/** The extra height of the scroll view's content below the footer. */
const BACKGROUND_EXTRA_HEIGHT: number = 64;
const HEADER_HEIGHT: number = 38;

/** A string for an image in a view's key: its path, or its resource id. */
function imageKey(image: CYLImage | undefined): string {
  if (image === undefined) {
    return '-';
  }
  if (typeof image === 'string') {
    return image as string;
  }
  return `r${(image as Resource).id}`;
}

/** `UICollectionView.elementKindSectionHeader`. */
export const CYLElementKindSectionHeader: string = 'UICollectionElementKindSectionHeader';

/** An item of `dataSource`: `kDataSourceCellTextKey` and, when it has one, `kDataSourceCellPictureKey`. */
class CYLMenuItemEntry {
  readonly text: string;
  readonly image: CYLImage | undefined;
  badge?: string;
  badgeAttributes?: Record<string, Object>;
  badgeLabel?: string;
  /** The room the badge takes; zero without one. */
  badgeMetrics: CYLTagBadgeMetrics = CYLTagBadgeMetrics.ZERO;

  constructor(text: string, image: CYLImage | undefined) {
    this.text = text;
    this.image = image;
  }
}

/** A section of `dataSource`: `Type` (the title) and `kDataSourceSectionKey` (the items). */
class CYLMenuSectionEntry {
  readonly type: string;
  readonly items: CYLMenuItemEntry[];

  constructor(type: string, items: CYLMenuItemEntry[]) {
    this.type = type;
    this.items = items;
  }
}

/** A header placed in the menu. */
export class CYLClassifyMenuHeaderFrame {
  readonly key: string;
  readonly header: CYLFilterHeaderView;
  readonly frame: CYLRect;

  constructor(key: string, header: CYLFilterHeaderView, frame: CYLRect) {
    this.key = key;
    this.header = header;
    this.frame = frame;
  }
}

/** A cell placed in the menu. */
export class CYLClassifyMenuCellFrame {
  readonly key: string;
  readonly cell: CYLCollectionViewCell;
  readonly frame: CYLRect;

  constructor(key: string, cell: CYLCollectionViewCell, frame: CYLRect) {
    this.key = key;
    this.cell = cell;
    this.frame = frame;
  }
}

/** The menu's headers and cells at a width, and the collection view's height. */
export class CYLClassifyMenuLayout {
  readonly headers: CYLClassifyMenuHeaderFrame[];
  readonly cells: CYLClassifyMenuCellFrame[];
  readonly collectionHeight: number;

  constructor(headers: CYLClassifyMenuHeaderFrame[], cells: CYLClassifyMenuCellFrame[], collectionHeight: number) {
    this.headers = headers;
    this.cells = cells;
    this.collectionHeight = collectionHeight;
  }
}

export class CYLClassifyMenuViewController implements CYLFilterHeaderViewDelegate, CYLTagAnimationContentModeProviding {
  /** The image fit of the menu's animated icons: `ImageFit.Contain` by default; a subclass may override it (iOS / Android). On HarmonyOS its
   * items (`CYLIndexPathButton`) draw no animated icon yet, so nothing asks it: kept for the same API on every platform.
   */
  tagItemAnimationViewContentMode(): ImageFit {
    return CYLTagAnimationContentMode.defaultFor(undefined);
  }

  /** The menu's sections and tags. */
  menuDataSource: CYLMenuDataSource | undefined = undefined;
  /** Receives the taps on tags. */
  menuDelegate: CYLMenuDelegate | undefined = undefined;
  /** A view above the tags, in the same scroll view. */
  menuHeaderView: WrappedBuilder<[]> | undefined = undefined;
  /** The navigation title ("Categories", localized). */
  readonly title: string = CYLMenuLocalizedString('CYLMenuTitle');

  private fontScaleStorage: number = 1;
  private footer: WrappedBuilder<[]> | undefined = undefined;
  private selected: CYLIndexPath | undefined = undefined;
  private defaultVisibleRowsStorage: number = 0;
  private dataSource: CYLMenuSectionEntry[] = [];
  private expandSectionArray: Set<number> = new Set<number>();
  /** Per section: the number of tags in each row; undefined recomputes it. */
  private cellsCountPerRow: number[][] | undefined = undefined;
  private collectionWidth: number = 0;
  private listeners: (() => void)[] = [];
  private loaded: boolean = false;
  /**
   * Sizes measured once per layout pass (issue #9), cleared by `clearLayoutCaches()`: the title font, the row height
   * and each title's width by text and font. The layout asks for every tag's size on each pass, and `cellHeight()`
   * went over every badged tag per request (O(tags × badged tags)), as iOS `CYLClassifyMenuViewController` did.
   */
  private measuredFont: CYLFont | undefined = undefined;
  private measuredCellHeight: number | undefined = undefined;
  private measuredTextWidths: Map<string, number> = new Map<string, number>();
  /** Bumped when the data is read again, so the view rebuilds every tag only then (part of the cells' keys). */
  private dataGeneration: number = 0;

  /** `init()`: a menu; set the data source, then show it with `CYLClassifyMenuView`. */
  constructor() {
  }

  /** The system font scale the tags are measured at; a change measures every tag again on the next layout. */
  get fontScale(): number {
    return this.fontScaleStorage;
  }

  set fontScale(value: number) {
    if (value !== this.fontScaleStorage) {
      this.fontScaleStorage = value;
      this.cellsCountPerRow = undefined;
      this.clearLayoutCaches();
    }
  }

  /**
   * A view below the tags, in the same scroll view, e.g. the results of the selected tag; as wide as the menu, as
   * high as its content. Call `updateMenuLayout()` after its content changes.
   */
  get menuFooterView(): WrappedBuilder<[]> | undefined {
    return this.footer;
  }

  set menuFooterView(value: WrappedBuilder<[]> | undefined) {
    this.footer = value;
    this.updateMenuLayout();
  }

  /**
   * The tag shown as selected (single choice), or undefined. Taps are reported to the menu delegate and do not change
   * it: set it from `menuDidSelectItem`.
   */
  get selectedIndexPath(): CYLIndexPath | undefined {
    return this.selected;
  }

  set selectedIndexPath(value: CYLIndexPath | undefined) {
    this.selected = value;
    this.notify();
  }

  /** The rows each section shows before its "more" button (at least 1, the default). */
  get defaultVisibleRows(): number {
    return this.defaultVisibleRowsStorage === 0 ? 1 : this.defaultVisibleRowsStorage;
  }

  set defaultVisibleRows(value: number) {
    this.defaultVisibleRowsStorage = Math.max(1, Math.floor(value));
    this.notify();
  }

  /** Reads the sections and tags from the data source again and folds every section. */
  reloadMenuData(): void {
    this.initData();
    this.expandSectionArray.clear();
    this.notify();
  }

  /** Lays the tags, the header and the footer out again, e.g. after the footer's content changed. */
  updateMenuLayout(): void {
    this.notify();
  }

  // UICollectionViewDataSource

  numberOfSections(): number {
    return this.dataSource.length;
  }

  numberOfItemsInSection(section: number): number {
    if (section < 0 || section >= this.dataSource.length) {
      return 0;
    }
    if (this.expandSectionArray.has(section)) {
      return this.dataSource[section].items.length;
    }
    return this.firstRowsCellCount(section);
  }

  /** `collectionView(_:cellForItemAt:)`: a configured cell for the item. */
  cellForItemAt(indexPath: CYLIndexPath): CYLCollectionViewCell {
    const cell = new CYLCollectionViewCell();
    const button = cell.button;
    const item = this.dataSource[indexPath.section].items[indexPath.item];
    if (item.image !== undefined) {
      button.setImage(item.image, CYLControlState.NORMAL);
      button.imageTitleSpacing = ITEM_BUTTON_IMAGE_TO_TEXT_MARGIN;
    } else {
      button.setImage(undefined, CYLControlState.NORMAL);
      button.imageTitleSpacing = 0;
    }
    button.setBadge(item.badge, item.badgeAttributes, item.badgeLabel);
    button.font = this.tagFont();
    button.setTitle(item.text, CYLControlState.NORMAL);
    button.setTitle(item.text, CYLControlState.SELECTED);
    button.section = indexPath.section;
    button.row = indexPath.item;
    cell.section = indexPath.section;
    cell.row = indexPath.item;
    cell.shouldShow = true;
    button.isSelected = this.isSelected(indexPath);
    return cell;
  }

  /** `collectionView(_:viewForSupplementaryElementOfKind:at:)`: the section's header (headers only). */
  viewForSupplementaryElementOfKind(kind: string, indexPath: CYLIndexPath): CYLFilterHeaderView | undefined {
    if (kind !== CYLElementKindSectionHeader) {
      return undefined;
    }
    const section = indexPath.section;
    const header = new CYLFilterHeaderView();
    const sectionTitle = this.dataSource[section]?.type;
    header.moreButton.isHidden = this.moreButtonHidden(section);
    header.delegate = this;
    header.titleButton.tag = section;
    header.moreButton.tag = section;
    header.moreButton.isSelected = this.expandSectionArray.has(section);
    header.titleButton.isAccessibilityHeader = true;
    header.moreButton.accessibilityHint = sectionTitle;
    header.titleButton.setTitle(sectionTitle, CYLControlState.NORMAL);
    header.titleButton.setTitle(sectionTitle, CYLControlState.SELECTED);
    const source = this.menuDataSource;
    const sectionImage = source?.menuImageForSection ? source.menuImageForSection(section) : undefined;
    header.titleButton.setImage(sectionImage, CYLControlState.NORMAL);
    return header;
  }

  // UICollectionViewDelegate

  didSelectItemAt(indexPath: CYLIndexPath): void {
    this.menuDelegate?.menuDidSelectItem?.(this, indexPath);
  }

  // CYLFilterHeaderViewDelegate

  filterHeaderViewDidTapMoreButton(headerView: CYLFilterHeaderView, moreButton: CYLRightImageButton): void {
    moreButton.isSelected = !moreButton.isSelected;
    this.setSection(moreButton.tag, moreButton.isSelected);
  }

  /**
   * `numberOfVisibleItems(inSection:)`: the number of items a section shows now, its first row or, when expanded, all
   * of them (Android `numberOfVisibleItemsInSection`).
   */
  numberOfVisibleItems(section: number): number {
    return this.numberOfItemsInSection(section);
  }

  /**
   * `setSection(_:expanded:)`: expands or folds a section, as its More button does (Android `setSectionExpanded`).
   */
  setSection(section: number, expanded: boolean): void {
    if (section < 0 || section >= this.dataSource.length) {
      return;
    }
    if (expanded) {
      this.expandSectionArray.add(section);
    } else {
      this.expandSectionArray.delete(section);
    }
    this.notify();
  }

  // UICollectionViewDelegateFlowLayout (left-aligned layout)

  sizeForItemAt(indexPath: CYLIndexPath): CYLSize {
    return new CYLSize(this.cellWidth(this.dataSource[indexPath.section].items[indexPath.item]), this.cellHeight());
  }

  minimumInteritemSpacingForSectionAt(section: number): number {
    return CELLS_HORIZONTAL_MARGIN;
  }

  referenceSizeForHeaderInSection(section: number): CYLSize {
    return new CYLSize(Math.max(0, this.collectionWidth - 50), HEADER_HEIGHT);
  }

  insetForSectionAt(section: number): CYLEdgeInsets {
    return new CYLEdgeInsets(COLLECTION_VIEW_TO_TOP_MARGIN, COLLECTION_VIEW_TO_LEFT_MARGIN,
      COLLECTION_VIEW_TO_BOTTOM_MARGIN, COLLECTION_VIEW_TO_RIGHT_MARGIN);
  }

  // Rendering

  /** Called by the view when the menu changes; returns a function that removes the listener. */
  addListener(listener: () => void): () => void {
    this.listeners.push(listener);
    return () => {
      this.listeners = this.listeners.filter((other: () => void) => other !== listener);
    };
  }

  /** The view's width changed (`viewDidLayoutSubviews`): measures every tag again. */
  setCollectionWidth(width: number): void {
    if (!this.loaded) {
      // viewDidLoad
      this.loaded = true;
      this.initData();
    }
    if (width > 0 && width !== this.collectionWidth) {
      this.collectionWidth = width;
      this.cellsCountPerRow = undefined;
      // As iOS: a new width measures again once (a first pass before the UI context existed only estimated widths).
      this.clearLayoutCaches();
    }
  }

  private windowOffset: number = 0;
  private windowViewport: number = 0;
  private windowContentTop: number = 0;
  private placedWindow?: CYLClassifyMenuLayout;
  private totalCells: number = 0;
  private totalHeaders: number = 0;

  /** Called by `CYLClassifyMenuView` after the window of built headers and cells changed. */
  windowDidChange?: () => void;

  /** The cells that have a view now (the window), and all of them: for checking the window on a device. */
  get builtCellCount(): number {
    return this.placedWindow?.cells.length ?? 0;
  }

  get totalCellCount(): number {
    return this.totalCells;
  }

  get builtHeaderCount(): number {
    return this.placedWindow?.headers.length ?? 0;
  }

  get totalHeaderCount(): number {
    return this.totalHeaders;
  }

  /**
   * The menu's scroll view scrolled (iOS `scrollViewDidScroll(_:)`, which moves the window of cells): remembers the
   * scroll position, `scrollOffset` of a `viewportHeight` tall view whose tags start `contentTop` below the top of its
   * content. Returns the layout of the new window (`windowed(layout)`), or undefined while the same headers and cells
   * are in it, so the caller rebuilds nothing.
   */
  scrollViewDidScroll(scrollOffset: number, viewportHeight: number, contentTop: number,
    layout: CYLClassifyMenuLayout): CYLClassifyMenuLayout | undefined {
    this.windowOffset = scrollOffset;
    this.windowViewport = viewportHeight;
    this.windowContentTop = contentTop;
    const placed = this.placedWindow;
    const next = this.windowed(layout);
    return placed !== undefined && CYLClassifyMenuViewController.sameWindow(placed, next) ? undefined : next;
  }

  private static sameWindow(a: CYLClassifyMenuLayout, b: CYLClassifyMenuLayout): boolean {
    return CYLClassifyMenuViewController.sameKeys(a.headers.map((h: CYLClassifyMenuHeaderFrame): string => h.key),
      b.headers.map((h: CYLClassifyMenuHeaderFrame): string => h.key)) &&
      CYLClassifyMenuViewController.sameKeys(a.cells.map((c: CYLClassifyMenuCellFrame): string => c.key),
        b.cells.map((c: CYLClassifyMenuCellFrame): string => c.key));
  }

  /** The windows are contiguous runs of one list, so the length and both ends tell them apart. */
  private static sameKeys(a: string[], b: string[]): boolean {
    return a.length === b.length && (a.length === 0 || (a[0] === b[0] && a[a.length - 1] === b[b.length - 1]));
  }

  /**
   * `layout` with only the headers and cells that touch the window (the screen and half a screen above and below it).
   * Every frame stays where it is and the height is kept, so the scroll range does not change.
   */
  windowed(layout: CYLClassifyMenuLayout): CYLClassifyMenuLayout {
    const range = cylClassifyMenuWindowRange(this.windowOffset, this.windowViewport, this.windowContentTop,
      layout.collectionHeight);
    const headers = cylFramesInWindow(layout.headers.map((h: CYLClassifyMenuHeaderFrame): CYLRect => h.frame),
      CONTENT_INSET_TOP, range).map((i: number): CYLClassifyMenuHeaderFrame => layout.headers[i]);
    const cells = cylFramesInWindow(layout.cells.map((c: CYLClassifyMenuCellFrame): CYLRect => c.frame),
      CONTENT_INSET_TOP, range).map((i: number): CYLClassifyMenuCellFrame => layout.cells[i]);
    const result = new CYLClassifyMenuLayout(headers, cells, layout.collectionHeight);
    this.placedWindow = result;
    this.totalCells = layout.cells.length;
    this.totalHeaders = layout.headers.length;
    return result;
  }

  /** The headers and cells of the menu (the flow layout's `prepare()`), with the collection view's height. */
  layout(): CYLClassifyMenuLayout {
    const layout = new CYLCollectionViewLeftAlignedLayout();
    const width = this.collectionWidth;
    const headers: CYLClassifyMenuHeaderFrame[] = [];
    const cells: CYLClassifyMenuCellFrame[] = [];
    let y = 0;
    for (let section = 0; section < this.numberOfSections(); section++) {
      const header = this.viewForSupplementaryElementOfKind(CYLElementKindSectionHeader, { section: section, item: 0 });
      const headerHeight = this.referenceSizeForHeaderInSection(section).height;
      if (header !== undefined) {
        // A stable key: what the header shows and where (issue #9: a counter in the key rebuilt every view per change).
        const key = [`h${section}`, this.dataGeneration, y, width, headerHeight, header.moreButton.isHidden,
          header.moreButton.isSelected, header.titleButton.currentTitle ?? '',
          imageKey(header.titleButton.currentImage)].join('|');
        headers.push(new CYLClassifyMenuHeaderFrame(key, header, new CYLRect(0, y, width, headerHeight)));
      }
      y += headerHeight;
      const sizes: CYLSize[] = [];
      const count = this.numberOfItemsInSection(section);
      for (let item = 0; item < count; item++) {
        sizes.push(this.sizeForItemAt({ section: section, item: item }));
      }
      const insets = this.insetForSectionAt(section);
      const placed = layout.frames(sizes, y, width, insets, this.minimumInteritemSpacingForSectionAt(section));
      for (let item = 0; item < count; item++) {
        const indexPath: CYLIndexPath = { section: section, item: item };
        const frame = placed.frames[item];
        // A stable key (issue #9): the tag, its frame, its selection and the data / font it was configured with, so a
        // selection or an expanded section rebuilds only the tags that changed, not every tag of the menu.
        const key = [`c${section}-${item}`, this.dataGeneration, this.fontScaleStorage, frame.x, frame.y, frame.width,
          frame.height, this.isSelected(indexPath)].join('|');
        cells.push(new CYLClassifyMenuCellFrame(key, this.cellForItemAt(indexPath), frame));
      }
      y = (count === 0 ? y + insets.top : placed.bottom) + insets.bottom;
    }
    return new CYLClassifyMenuLayout(headers, cells,
      y + COLLECTION_VIEW_TO_TOP_MARGIN + COLLECTION_VIEW_TO_BOTTOM_MARGIN);
  }

  // Private

  private notify(): void {
    for (const listener of this.listeners) {
      listener();
    }
  }

  private initData(): void {
    this.cellsCountPerRow = undefined;
    this.clearLayoutCaches();
    this.dataGeneration++;
    const sections: CYLMenuSectionEntry[] = [];
    const source = this.menuDataSource;
    if (source !== undefined) {
      for (let section = 0; section < source.numberOfSectionsInMenu(); section++) {
        const items: CYLMenuItemEntry[] = [];
        for (let item = 0; item < source.menuNumberOfItemsInSection(section); item++) {
          const indexPath: CYLIndexPath = { section: section, item: item };
          const image = source.menuImageForItem ? source.menuImageForItem(indexPath) : undefined;
          const entry = new CYLMenuItemEntry(source.menuTitleForItem(indexPath), image);
          entry.badge = source.menuBadgeValueForItem?.(indexPath);
          if (entry.badge !== undefined) {
            entry.badgeAttributes = source.menuBadgeAttributesForItem?.(indexPath);
            entry.badgeLabel = source.menuBadgeAccessibilityLabelForItem?.(indexPath);
            entry.badgeMetrics = CYLTagBadgeMetrics.of(entry.badge, entry.badgeAttributes);
          }
          items.push(entry);
        }
        sections.push(new CYLMenuSectionEntry(source.menuTitleForSection(section), items));
      }
    }
    this.dataSource = sections;
  }

  private isSelected(indexPath: CYLIndexPath): boolean {
    const selected = this.selected;
    return selected !== undefined && selected.section === indexPath.section && selected.item === indexPath.item;
  }

  private rowsOf(section: number): number[] {
    if (this.cellsCountPerRow === undefined) {
      this.cellsCountPerRow = this.dataSource.map((entry: CYLMenuSectionEntry) => this.cellsInPerRow(entry.items));
    }
    return this.cellsCountPerRow[section] ?? [];
  }

  /** `cyl_judgeMoreButtonShowWhenDefaultRowsCount:`: the "more" button shows when the section has more rows. */
  private moreButtonHidden(section: number): boolean {
    return this.rowsOf(section).length <= this.defaultVisibleRows;
  }

  /** The tags a folded section shows: those of its first `defaultVisibleRows` rows. */
  private firstRowsCellCount(section: number): number {
    let count = 0;
    this.rowsOf(section).slice(0, this.defaultVisibleRows).forEach((cells: number) => {
      count += cells;
    });
    return count;
  }

  private cellsInPerRow(items: CYLMenuItemEntry[]): number[] {
    const availableWidth = Math.max(0, this.collectionWidth - COLLECTION_VIEW_TO_LEFT_MARGIN -
      COLLECTION_VIEW_TO_RIGHT_MARGIN);
    let usedWidth = 0;
    let count = 0;
    const cellCounts: number[] = [];
    for (const item of items) {
      const width = this.cellWidth(item);
      if (count > 0 && usedWidth + CELLS_HORIZONTAL_MARGIN + width > availableWidth) {
        cellCounts.push(count);
        count = 0;
        usedWidth = 0;
      }
      usedWidth += (count > 0 ? CELLS_HORIZONTAL_MARGIN : 0) + width;
      count++;
    }
    if (count > 0) {
      cellCounts.push(count);
    }
    return cellCounts;
  }

  /** Drops the measured font, row height and title widths (data or font scale changed). */
  private clearLayoutCaches(): void {
    this.measuredFont = undefined;
    this.measuredCellHeight = undefined;
    this.measuredTextWidths.clear();
  }

  /** The title font at `fontScale`, built once until the caches are cleared (issue #9). */
  private tagFont(): CYLFont {
    if (this.measuredFont === undefined) {
      this.measuredFont = CYLTagMetrics.titleFont(this.fontScaleStorage);
    }
    return this.measuredFont;
  }

  /**
   * One height for every row, tall enough for each badge above a title without an image. Computed once until the
   * caches are cleared (data or font scale changed), as Android's CYLClassifyMenu does in one measure pass: the layout
   * asks for every tag's size, and computing it per tag went over every badged tag each time (issue #9).
   */
  private cellHeight(): number {
    if (this.measuredCellHeight !== undefined) {
      return this.measuredCellHeight;
    }
    const font = this.tagFont();
    let height = CYLTagMetrics.tagHeight(font, CELL_HEIGHT);
    for (const section of this.dataSource) {
      for (const item of section.items) {
        if (item.image === undefined && !item.badgeMetrics.isEmpty) {
          height = Math.max(height,
            Math.ceil(CYLTagButtonMetrics.lineHeight(font)) + item.badgeMetrics.titleSpace.height);
        }
      }
    }
    this.measuredCellHeight = height;
    return height;
  }

  /** The title's width in `font`: measured once per text and font until the caches are cleared (issue #9). */
  private textWidth(text: string, font: CYLFont): number {
    const key = `${font.size}|${font.weight}|${text}`;
    const measured = this.measuredTextWidths.get(key);
    if (measured !== undefined) {
      return measured;
    }
    const width = CYLTagButtonMetrics.textMeasurer(text, font);
    // Not an estimate made before a UI context exists (PR #74 review, third round).
    if (CYLTagButtonMetrics.measurementsAreFinal) {
      this.measuredTextWidths.set(key, width);
    }
    return width;
  }

  /** The tag's width, at most the menu's: its title is measured once (`textWidth`), the clamp applied at use. */
  private cellWidth(item: CYLMenuItemEntry): number {
    const textWidth = this.textWidth(item.text, this.tagFont());
    const margin = item.image !== undefined ? CELL_BUTTON_CENTER_TO_BORDER_MARGIN * 2 :
      CELL_BUTTON_CENTER_TO_BORDER_MARGIN;
    const limitWidth = Math.max(0, this.collectionWidth - COLLECTION_VIEW_TO_LEFT_MARGIN -
      COLLECTION_VIEW_TO_RIGHT_MARGIN);
    // A badge takes room beside the image, or after a title without one.
    const badge = item.image !== undefined ? item.badgeMetrics.room.width : item.badgeMetrics.titleSpace.width;
    return Math.min(Math.ceil(textWidth) + margin + badge, limitWidth);
  }
}

/** Renders a `CYLClassifyMenuViewController`: the header, the sections of tags and the footer in a scroll view. */
@Component
export struct CYLClassifyMenuView {
  controller: CYLClassifyMenuViewController = new CYLClassifyMenuViewController();
  @State private menuLayout: CYLClassifyMenuLayout = new CYLClassifyMenuLayout([], [], 0);
  /** The part of `menuLayout` that has views: near the screen (issue #9, `CYLClassifyMenuViewController.windowed`). */
  @State private windowLayout: CYLClassifyMenuLayout = new CYLClassifyMenuLayout([], [], 0);
  private fullLayout: CYLClassifyMenuLayout = new CYLClassifyMenuLayout([], [], 0);
  private scroller: Scroller = new Scroller();
  private viewportHeight: number = 0;
  private contentTop: number = 0;
  @State private viewWidth: number = 0;
  private removeListener?: () => void;

  aboutToAppear(): void {
    CYLUIContext.remember(this.getUIContext());
    this.removeListener = this.controller.addListener(() => this.relayout());
  }

  aboutToDisappear(): void {
    if (this.removeListener !== undefined) {
      this.removeListener();
    }
  }

  private relayout(): void {
    this.controller.setCollectionWidth(this.viewWidth);
    this.fullLayout = this.controller.layout();
    this.menuLayout = this.fullLayout;
    this.windowLayout = this.controller.windowed(this.fullLayout);
    this.controller.windowDidChange?.();
  }

  /** The menu scrolled (or was resized): builds the headers and cells near the screen. */
  private scrollViewDidScroll(): void {
    const next = this.controller.scrollViewDidScroll(Math.max(0, this.scroller.currentOffset().yOffset), this.viewportHeight,
      this.contentTop, this.fullLayout);
    if (next !== undefined) {
      this.windowLayout = next;
      this.controller.windowDidChange?.();
    }
  }

  build() {
    Scroll(this.scroller) {
      Column() {
        if (this.controller.menuHeaderView !== undefined) {
          this.controller.menuHeaderView.builder()
        }
        Stack({ alignContent: Alignment.TopStart }) {
          ForEach(this.windowLayout.headers, (entry: CYLClassifyMenuHeaderFrame) => {
            Column() {
              CYLFilterHeaderViewComponent({ header: entry.header, viewWidth: entry.frame.width, viewHeight: entry.frame.height })
            }
            .position({ x: entry.frame.x, y: entry.frame.y + CONTENT_INSET_TOP })
          }, (entry: CYLClassifyMenuHeaderFrame) => entry.key)
          ForEach(this.windowLayout.cells, (entry: CYLClassifyMenuCellFrame) => {
            Column() {
              CYLCollectionViewCellView({
                cell: entry.cell,
                onTap: () => this.controller.didSelectItemAt({ section: entry.cell.section, item: entry.cell.row })
              })
            }
            .position({ x: entry.frame.x, y: entry.frame.y + CONTENT_INSET_TOP })
            .width(entry.frame.width)
            .height(entry.frame.height)
          }, (entry: CYLClassifyMenuCellFrame) => entry.key)
        }
        .width('100%')
        .height(this.menuLayout.collectionHeight)
        .backgroundColor(CYLColor.WHITE)
        .onAreaChange((oldArea: Area, newArea: Area) => {
          const top = Number(newArea.position.y);
          if (top !== this.contentTop) {
            this.contentTop = top;
            this.scrollViewDidScroll();
          }
          const width = Number(newArea.width);
          if (width !== this.viewWidth) {
            this.viewWidth = width;
            this.relayout();
          }
        })
        if (this.controller.menuFooterView !== undefined) {
          Column() {
            this.controller.menuFooterView.builder()
          }
          .width('100%')
        }
      }
      .width('100%')
      .padding({ bottom: BACKGROUND_EXTRA_HEIGHT })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
    .align(Alignment.Top)
    .backgroundColor(CYLColor.rgb(252 / 255, 252 / 255, 252 / 255))
    .onDidScroll(() => this.scrollViewDidScroll())
    .onAreaChange((oldArea: Area, newArea: Area) => {
      const height = Number(newArea.height);
      if (height !== this.viewportHeight) {
        this.viewportHeight = height;
        this.scrollViewDidScroll();
      }
    })
  }
}
