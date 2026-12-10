import { CYLUIContext } from '../core/CYLUIContext';
/**
 * iOS `CYLMultipleFilterController.swift`, migrated from Android `CYLMultipleFilter.kt`: a side panel with a
 * multiple-choice filter: the sections and items come from `menuDataSource`; taps, the confirmation and the selection
 * are reported to `menuDelegate`. Items the data source marks exclusive ("All") are selected alone in their section.
 * `CYLMultipleFilterView` renders it.
 */
import { CYLIndexPath } from '../components/CYLTagListModel';
import { CYLTagButtonMetrics } from '../components/CYLTagListState';
import { CYLMenuDataSource, CYLMenuDefaults, CYLMenuDelegate } from '../core/CYLMenuDataSource';
import { CYLTagMetrics } from '../core/CYLTagMetrics';
import { CYLControlState, CYLFont, CYLRect, CYLSize } from '../core/CYLTypes';
import { CYLFilterBaseController, CYLFilterPanelView } from './CYLFilterBaseController';
import {
  CYLFilterCollectionCell, CYLFilterCollectionCellView, CYLMultipleFilterHeaderView,
  CYLMultipleFilterHeaderViewComponent
} from './CYLFilterCollectionCell';
import { CYLElementKindSectionHeader } from './CYLClassifyMenuViewController';
import { CYLTagAnimationContentMode, CYLTagAnimationContentModeProviding } from '../core/CYLTagAnimationContentMode';

const CELLS_HORIZONTAL_MARGIN: number = 12;
const CELL_HEIGHT: number = 30;
const CELL_TEXT_PADDING: number = 16;

export class CYLMultipleFilterHeaderFrame {
  readonly key: string;
  readonly header: CYLMultipleFilterHeaderView;
  readonly frame: CYLRect;

  constructor(key: string, header: CYLMultipleFilterHeaderView, frame: CYLRect) {
    this.key = key;
    this.header = header;
    this.frame = frame;
  }
}

export class CYLMultipleFilterCellFrame {
  readonly key: string;
  readonly indexPath: CYLIndexPath;
  readonly cell: CYLFilterCollectionCell;
  readonly frame: CYLRect;

  constructor(key: string, indexPath: CYLIndexPath, cell: CYLFilterCollectionCell, frame: CYLRect) {
    this.key = key;
    this.indexPath = indexPath;
    this.cell = cell;
    this.frame = frame;
  }
}

export class CYLMultipleFilterLayout {
  readonly headers: CYLMultipleFilterHeaderFrame[];
  readonly cells: CYLMultipleFilterCellFrame[];
  readonly height: number;

  constructor(headers: CYLMultipleFilterHeaderFrame[], cells: CYLMultipleFilterCellFrame[], height: number) {
    this.headers = headers;
    this.cells = cells;
    this.height = height;
  }
}

export class CYLMultipleFilterController extends CYLFilterBaseController implements CYLTagAnimationContentModeProviding {
  /** The image fit of the filter's animated icons: `ImageFit.Contain` by default; a subclass may override it (iOS / Android). On HarmonyOS its
   * items (`CYLIndexPathButton`) draw no animated icon yet, so nothing asks it: kept for the same API on every platform.
   */
  tagItemAnimationViewContentMode(): ImageFit {
    return CYLTagAnimationContentMode.defaultFor(undefined);
  }

  /** The menu's sections and items. */
  menuDataSource: CYLMenuDataSource | undefined = undefined;
  /** Receives taps, the confirmed selection and selection changes. */
  menuDelegate: CYLMenuDelegate | undefined = undefined;
  /** The items' titles, per section. */
  private titles: string[][] = [];
  /** Whether each item is selected, per section (the same shape as `titles`). */
  private selection: boolean[][] = [];
  private loaded: boolean = false;
  private fontScaleStorage: number = 1;
  /**
   * The title font and each title's width by text and font (issue #9), measured once until the titles or the font
   * scale change (`clearMeasurements()`): the layout asks for every tag's size on each pass, as iOS
   * `CYLMultipleFilterController` and Android measure each tag once.
   */
  private measuredFont: CYLFont | undefined = undefined;
  private measuredTextWidths: Map<string, number> = new Map<string, number>();
  /** Bumped when the titles are read again, so the view rebuilds every tag only then (part of the cells' keys). */
  private dataGeneration: number = 0;

  constructor() {
    super();
    this.collectionView.contentInsetTop = 50;
  }

  /** The system font scale the tags are measured at; a change measures every tag again on the next layout. */
  get fontScale(): number {
    return this.fontScaleStorage;
  }

  set fontScale(value: number) {
    if (value !== this.fontScaleStorage) {
      this.fontScaleStorage = value;
      this.clearMeasurements();
    }
  }

  /** Reloads the list from the current selection, without asking the data source again. */
  refreshFilterParams(): void {
    this.notify();
  }

  /**
   * Reads the sections and items from the data source again; each section starts with its first exclusive item
   * selected.
   */
  reloadMenuData(): void {
    this.loaded = true;
    const titles: string[][] = [];
    const selection: boolean[][] = [];
    const source = this.menuDataSource;
    if (source !== undefined) {
      for (let section = 0; section < source.numberOfSectionsInMenu(); section++) {
        const items: string[] = [];
        const states: boolean[] = [];
        let selectedExclusive = false;
        for (let item = 0; item < source.menuNumberOfItemsInSection(section); item++) {
          const indexPath: CYLIndexPath = { section: section, item: item };
          items.push(source.menuTitleForItem(indexPath));
          const exclusive = CYLMenuDefaults.isExclusive(source, indexPath);
          states.push(exclusive && !selectedExclusive);
          selectedExclusive = selectedExclusive || exclusive;
        }
        titles.push(items);
        selection.push(states);
      }
    }
    this.titles = titles;
    this.selection = selection;
    this.clearMeasurements();
    this.dataGeneration++;
    this.notify();
  }

  /** The selected items, section by section. */
  selectedIndexPaths(): CYLIndexPath[] {
    const paths: CYLIndexPath[] = [];
    this.selection.forEach((states: boolean[], section: number) => {
      states.forEach((selected: boolean, item: number) => {
        if (selected) {
          paths.push({ section: section, item: item });
        }
      });
    });
    return paths;
  }

  /**
   * Selects exactly these items. Throws for an item outside the menu, or when an exclusive item would share its
   * section with another selected item (iOS raises `NSInvalidArgumentException`).
   */
  setSelectedIndexPaths(indexPaths: CYLIndexPath[]): void {
    this.loadIfNeeded();
    const exclusiveSections = new Set<number>();
    const otherSections = new Set<number>();
    for (const path of indexPaths) {
      if (path.section < 0 || path.section >= this.titles.length || path.item < 0 ||
        path.item >= this.titles[path.section].length) {
        throw new Error(`Invalid menu selection: [${path.section}, ${path.item}]`);
      }
      const exclusive = this.isExclusive(path);
      if ((exclusive && (exclusiveSections.has(path.section) || otherSections.has(path.section))) ||
        (!exclusive && exclusiveSections.has(path.section))) {
        throw new Error(`Exclusive selection conflicts in section ${path.section}`);
      }
      if (exclusive) {
        exclusiveSections.add(path.section);
      } else {
        otherSections.add(path.section);
      }
    }
    this.selection = this.selection.map((states: boolean[]) => states.map(() => false));
    for (const path of indexPaths) {
      this.selection[path.section][path.item] = true;
    }
    this.notify();
  }

  // Actions

  confirmButtonClicked(sender?: Object): void {
    this.menuDelegate?.menuDidConfirmSelectedItems?.(this, this.selectedIndexPaths());
    super.confirmButtonClicked(sender);
  }

  restoreButtonClicked(sender?: Object): void {
    this.reloadMenuData();
    this.confirmButtonClicked(sender);
  }

  // UICollectionViewDataSource

  numberOfSections(): number {
    return this.titles.length;
  }

  numberOfItemsInSection(section: number): number {
    return section >= 0 && section < this.titles.length ? this.titles[section].length : 0;
  }

  /** `collectionView(_:viewForSupplementaryElementOfKind:at:)`: the section's header (headers only). */
  viewForSupplementaryElementOfKind(kind: string, indexPath: CYLIndexPath): CYLMultipleFilterHeaderView | undefined {
    if (kind !== CYLElementKindSectionHeader) {
      return undefined;
    }
    const header = new CYLMultipleFilterHeaderView();
    header.titleLabel = this.menuDataSource?.menuTitleForSection(indexPath.section) ?? '';
    return header;
  }

  cellForItemAt(indexPath: CYLIndexPath): CYLFilterCollectionCell {
    const cell = new CYLFilterCollectionCell();
    const button = cell.titleButton;
    const text = this.title(indexPath);
    button.setTitle(text, CYLControlState.NORMAL);
    button.setTitle(text, CYLControlState.SELECTED);
    button.font = this.tagFont();
    button.isSelected = this.isSelected(indexPath);
    button.section = indexPath.section;
    button.row = indexPath.item;
    return cell;
  }

  // UICollectionViewDelegate

  didSelectItemAt(indexPath: CYLIndexPath): void {
    if (indexPath.section < 0 || indexPath.section >= this.selection.length) {
      return;
    }
    let setting = this.selection[indexPath.section].slice();
    const section = indexPath.section;
    const hasExclusive = this.menuDataSource?.menuItemIsExclusive !== undefined;
    if (this.isExclusive(indexPath)) {
      setting = setting.map((value: boolean, item: number) => item === indexPath.item);
    } else {
      setting[indexPath.item] = !setting[indexPath.item];
      for (let item = 0; item < setting.length; item++) {
        if (this.isExclusive({ section: section, item: item })) {
          setting[item] = false;
        }
      }
      if (hasExclusive && !setting.includes(true)) {
        // Nothing left selected: fall back to the section's first exclusive item ("All").
        for (let item = 0; item < setting.length; item++) {
          if (this.isExclusive({ section: section, item: item })) {
            setting[item] = true;
            break;
          }
        }
      }
    }
    this.selection[section] = setting;
    this.notify();
    this.menuDelegate?.menuDidSelectItem?.(this, indexPath);
  }

  // UICollectionViewDelegateFlowLayout

  sizeForItemAt(indexPath: CYLIndexPath): CYLSize {
    const font = this.tagFont();
    const width = Math.ceil(this.textWidth(this.title(indexPath), font));
    return new CYLSize(this.limitedCellWidth(width), CYLTagMetrics.tagHeight(font, CELL_HEIGHT));
  }

  minimumInteritemSpacingForSectionAt(section: number): number {
    return CELLS_HORIZONTAL_MARGIN;
  }

  // Rendering

  /** The headers and cells of the list at the panel's width. */
  layout(): CYLMultipleFilterLayout {
    this.loadIfNeeded();
    const width = this.collectionView.width;
    const headers: CYLMultipleFilterHeaderFrame[] = [];
    const cells: CYLMultipleFilterCellFrame[] = [];
    let y = 0;
    for (let section = 0; section < this.numberOfSections(); section++) {
      const header = this.viewForSupplementaryElementOfKind(CYLElementKindSectionHeader, { section: section, item: 0 });
      const headerHeight = this.referenceSizeForHeaderInSection(section).height;
      if (header !== undefined) {
        // A stable key: what the header shows and where (issue #9: a counter in the key rebuilt every view per change).
        const key = [`h${section}`, this.dataGeneration, y, width, headerHeight, header.titleLabel].join('|');
        headers.push(new CYLMultipleFilterHeaderFrame(key, header, new CYLRect(0, y, width, headerHeight)));
      }
      y += headerHeight;
      const count = this.numberOfItemsInSection(section);
      const sizes: CYLSize[] = [];
      for (let item = 0; item < count; item++) {
        sizes.push(this.sizeForItemAt({ section: section, item: item }));
      }
      const insets = this.insetForSectionAt(section);
      const placed = this.collectionView.collectionViewLayout.frames(sizes, y, width, insets,
        this.minimumInteritemSpacingForSectionAt(section));
      for (let item = 0; item < count; item++) {
        const indexPath: CYLIndexPath = { section: section, item: item };
        const frame = placed.frames[item];
        // A stable key (issue #9): the tag, its frame, its selection and the data / font it was configured with, so a
        // tap rebuilds only the tags whose selection changed, not every tag of the list.
        const key = [`c${section}-${item}`, this.dataGeneration, this.fontScaleStorage, frame.x, frame.y, frame.width,
          frame.height, this.isSelected(indexPath)].join('|');
        cells.push(new CYLMultipleFilterCellFrame(key, indexPath, this.cellForItemAt(indexPath), frame));
      }
      y = (count === 0 ? y + insets.top : placed.bottom) + insets.bottom;
    }
    return new CYLMultipleFilterLayout(headers, cells, y);
  }

  // Private

  /** `viewDidLoad` reads the data source once. */
  private loadIfNeeded(): void {
    if (!this.loaded) {
      this.reloadMenuData();
    }
  }

  private isExclusive(indexPath: CYLIndexPath): boolean {
    const source = this.menuDataSource;
    return source !== undefined && CYLMenuDefaults.isExclusive(source, indexPath);
  }

  private title(indexPath: CYLIndexPath): string {
    const items = this.titles[indexPath.section];
    return items !== undefined && indexPath.item >= 0 && indexPath.item < items.length ? items[indexPath.item] : '';
  }

  private isSelected(indexPath: CYLIndexPath): boolean {
    const states = this.selection[indexPath.section];
    return states !== undefined && indexPath.item >= 0 && indexPath.item < states.length && states[indexPath.item];
  }

  /** The title font at `fontScale`, built once until the measurements are cleared (issue #9). */
  private tagFont(): CYLFont {
    if (this.measuredFont === undefined) {
      this.measuredFont = CYLTagMetrics.titleFont(this.fontScaleStorage);
    }
    return this.measuredFont;
  }

  /** The title's width in `font`: measured once per text and font until the measurements are cleared (issue #9). */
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

  /** Drops the measured font and title widths (the titles or the font scale changed). */
  private clearMeasurements(): void {
    this.measuredFont = undefined;
    this.measuredTextWidths.clear();
  }

  private limitedCellWidth(cellWidth: number): number {
    const inset = CYLFilterBaseController.sectionInset;
    const limitWidth = Math.max(0, this.collectionView.width - inset.left - inset.right);
    return Math.min(cellWidth + CELL_TEXT_PADDING, limitWidth);
  }
}

/** Renders a `CYLMultipleFilterController`: place it in a `Stack` above the host's content and call `show()`. */
@Component
export struct CYLMultipleFilterView {
  controller: CYLMultipleFilterController = new CYLMultipleFilterController();
  @State private filterLayout: CYLMultipleFilterLayout = new CYLMultipleFilterLayout([], [], 0);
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
    this.filterLayout = this.controller.layout();
  }

  @Builder
  list() {
    Stack({ alignContent: Alignment.TopStart }) {
      ForEach(this.filterLayout.headers, (entry: CYLMultipleFilterHeaderFrame) => {
        Column() {
          CYLMultipleFilterHeaderViewComponent({ header: entry.header, viewWidth: entry.frame.width })
        }
        .position({ x: entry.frame.x, y: entry.frame.y })
      }, (entry: CYLMultipleFilterHeaderFrame) => entry.key)
      ForEach(this.filterLayout.cells, (entry: CYLMultipleFilterCellFrame) => {
        Column() {
          CYLFilterCollectionCellView({
            cell: entry.cell,
            onTap: () => this.controller.didSelectItemAt(entry.indexPath)
          })
        }
        .position({ x: entry.frame.x, y: entry.frame.y })
        .width(entry.frame.width)
        .height(entry.frame.height)
      }, (entry: CYLMultipleFilterCellFrame) => entry.key)
    }
    .width('100%')
    .height(this.filterLayout.height)
    .onAreaChange((oldArea: Area, newArea: Area) => {
      const width = Number(newArea.width);
      if (width > 0 && width !== this.controller.collectionView.width) {
        this.controller.collectionView.width = width;
        this.relayout();
      }
    })
  }

  build() {
    CYLFilterPanelView({ controller: this.controller }) {
      this.list()
    }
  }
}
