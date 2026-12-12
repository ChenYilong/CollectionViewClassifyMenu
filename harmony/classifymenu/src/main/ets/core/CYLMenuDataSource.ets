/**
 * The data source and delegate of a menu, as iOS `CYLMenuDataSource.swift`. ArkTS interfaces have no default
 * methods: the four required data source methods are methods, every optional one is an optional function property, and
 * `CYLMenuDefaults` gives the iOS default of each (the value when a data source does not implement it).
 */
import { CYLTagListCacheItem } from './CYLTagListCache';
import { CYLIndexPath } from '../components/CYLTagListModel';
import { CYLMenuStyle } from './CYLMenuStyle';
import { CYLImage } from './CYLTypes';

/** What an item of a tag list is: a tag (the default), or "+ 新建标签", which asks for a name. */
export enum CYLMenuItemType {
  tag = 0,
  create = 1
}

/** The sections and items of a menu, owned by the host. */
export interface CYLMenuDataSource {
  numberOfSectionsInMenu(): number;
  menuNumberOfItemsInSection(section: number): number;
  menuTitleForSection(section: number): string;
  menuTitleForItem(indexPath: CYLIndexPath): string;

  /**
   * The item's subtitle, shown in a callout with an arrow on a long press when the list's `longPressAction` includes
   * `CYLTagLongPressActions.callout` (a longer description of a short title). undefined or empty: none.
   */
  menuSubtitleForItem?: (indexPath: CYLIndexPath) => string | undefined;

  /** An image shown before the title (a resource or a path). */
  menuImageForItem?: (indexPath: CYLIndexPath) => CYLImage | undefined;
  /**
   * Whether the item's icon is shown at the image's own size (`CYLImageOwnSize`) instead of the style's `imageSize`;
   * false (the default) otherwise. An animated icon keeps its size.
   */
  menuKeepsImageSizeForItem?: (indexPath: CYLIndexPath) => boolean;
  /** The image of a selected item. */
  menuSelectedImageForItem?: (indexPath: CYLIndexPath) => CYLImage | undefined;
  /**
   * The item's badge (`CYLTagButton.badgeValue`): undefined none, '' a dot, otherwise the text, drawn by CYLBadge on
   * the icon's trailing top corner, or whole after the title of an item without an icon.
   */
  menuBadgeValueForItem?: (indexPath: CYLIndexPath) => string | undefined;
  /** The badge's style, by the keys of `CYLBadgeAttributeKey`; undefined is CYLBadge's own look. */
  menuBadgeAttributesForItem?: (indexPath: CYLIndexPath) => Record<string, Object> | undefined;
  /** What the screen reader reads for the badge instead of its text. */
  menuBadgeAccessibilityLabelForItem?: (indexPath: CYLIndexPath) => string | undefined;
  /** A Lottie animation played as the item's icon: `asset:<rawfile path>` or the JSON text. */
  menuAnimationURLForItem?: (indexPath: CYLIndexPath) => string | undefined;
  /** The progress (0...1) the animation rests at while not selected. */
  menuAnimationRestingProgressForItem?: (indexPath: CYLIndexPath) => number | undefined;
  /** The style of a section (the list's style when undefined). */
  menuStyleForSection?: (section: number) => CYLMenuStyle | undefined;
  /** The style of one item (its section's style when undefined). */
  menuStyleForItem?: (indexPath: CYLIndexPath) => CYLMenuStyle | undefined;
  /** The icon of a section header. */
  menuImageForSection?: (section: number) => CYLImage | undefined;
  /**
   * A view at the trailing end of a section header, left of a trailing fold control, at most
   * `CYLHeaderAccessoryMaxFraction` (30%) of the header's inner width (a builder that takes the section; ArkTS passes builders as WrappedBuilder).
   */
  menuAccessoryViewForSection?: (section: number) => WrappedBuilder<[number]> | undefined;
  menuItemIsEnabled?: (indexPath: CYLIndexPath) => boolean;
  /** An item that clears the other selected items of its section (the "全部" of a filter). */
  menuItemIsExclusive?: (indexPath: CYLIndexPath) => boolean;
  menuItemIsSelectable?: (indexPath: CYLIndexPath) => boolean;
  menuItemType?: (indexPath: CYLIndexPath) => CYLMenuItemType;
  menuAccessibilityHintForItem?: (indexPath: CYLIndexPath) => string | undefined;
  menuShowsMoreButtonInSection?: (section: number) => boolean;
  menuAccessibilityLabelForMoreButtonInSection?: (section: number) => string | undefined;
  menuItemIsDeletable?: (indexPath: CYLIndexPath) => boolean;
  menuRemoveItem?: (indexPath: CYLIndexPath) => void;
  /** Implemented when the list may reorder items (iOS: `respondsToSelector:`). */
  menuMoveItem?: (from: CYLIndexPath, to: CYLIndexPath) => void;
  /**
   * `menuSectionAllowsEditing(_:)`: whether a section takes part in `CYLTagListState`'s editing mode (delete indicators,
   * reordering); true when not implemented.
   */
  menuSectionAllowsEditing?: (section: number) => boolean;
  /**
   * `menuCacheKey(forSection:)`: the key the list saves a section's titles under in its cache (`cachePolicy`), stable
   * when sections come and go (e.g. "mine"); the section's index when not implemented.
   */
  menuCacheKeyForSection?: (section: number) => string;
  /**
   * `menuIdentifierForItem(at:)`: the item's stable identifier (a database id), kept by the list's cache and sync so a
   * reorder or a rename never loses what the item stands for; its title when not implemented.
   */
  menuIdentifierForItem?: (indexPath: CYLIndexPath) => string;
  /**
   * `menuRenameItem(at:to:)`: rename the item in your data. Implementing it shows the rename indicator (an edit icon
   * before the delete indicator) in editing mode; its submit calls this, then the list reloads, saves its cache and
   * calls `menuDidRenameItem`.
   */
  menuRenameItem?: (indexPath: CYLIndexPath, title: string) => void;
  /**
   * `menuShowsClearButton(forSection:)`: shows a clear button (the trash icon, `CYLMenuStyle.clearButtonImage`) at the
   * trailing end of the section's header; a tap calls `menuDidTapClearButtonInSection` and `clearButtonHandler`. False
   * when not implemented.
   */
  menuShowsClearButtonForSection?: (section: number) => boolean;
}

/**
 * Selection, new items, folding, height, the More button, deletion, long press, reordering and dragging of a menu.
 * Every method is optional; `menu` is the list that calls it.
 */
export interface CYLMenuDelegate {
  menuShouldSelectItem?: (menu: Object, indexPath: CYLIndexPath) => boolean;
  menuDidSelectItem?: (menu: Object, indexPath: CYLIndexPath) => void;
  menuDidRequestNewItemWithName?: (menu: Object, name: string, indexPath: CYLIndexPath) => void;
  menuDidDeselectItem?: (menu: Object, indexPath: CYLIndexPath) => void;
  menuDidChangeSelectedItems?: (menu: Object, indexPaths: CYLIndexPath[]) => void;
  /**
   * `menuDidChangeReordering(_:reordering:)`: a drag (reordering) started (true) or ended (false: a drop or a cancelled
   * touch), once per change, as the mini program's `reorderingchange`; a container turns its own scrolling off while it
   * is true.
   */
  menuDidChangeReordering?: (menu: Object, reordering: boolean) => void;
  /**
   * `menuDidChangeSmearing(_:smearing:)`: a word picker smear (`allowsSmearSelection`) started (true) or ended (false),
   * once per change, as the mini program's `smearingchange`.
   */
  menuDidChangeSmearing?: (menu: Object, smearing: boolean) => void;
  menuDidConfirmSelectedItems?: (menu: Object, indexPaths: CYLIndexPath[]) => void;
  menuDidChangeExpanded?: (menu: Object, expanded: boolean, section: number) => void;
  menuDidChangeContentHeight?: (menu: Object, height: number) => void;
  menuDidTapMoreButtonInSection?: (menu: Object, section: number) => void;
  menuDidDeleteItem?: (menu: Object, indexPath: CYLIndexPath) => void;
  menuDidLongPressItem?: (menu: Object, indexPath: CYLIndexPath) => void;
  menuDidMoveItem?: (menu: Object, from: CYLIndexPath, to: CYLIndexPath) => void;
  menuDidBeginDraggingSelectedItem?: (menu: Object, indexPath: CYLIndexPath) => void;
  /** `menu(_:didChangeEditing:)`: the list entered (true) or left (false) editing mode (`setEditing`). */
  menuDidChangeEditing?: (menu: Object, editing: boolean) => void;
  /**
   * `menu(_:didFinishEditingWithTitles:)`: the list's editing ended; the edited sections' titles by cache key
   * (`cacheKeyForSection`), in their new order, already saved to its cache: upload them to your server here.
   */
  menuDidFinishEditingWithTitles?: (menu: Object, titles: Map<string, string[]>) => void;
  /** `menu(_:didFinishEditingWithItems:)`: the same edited sections as items (stable identifier and title). */
  menuDidFinishEditingWithItems?: (menu: Object, items: Map<string, CYLTagListCacheItem[]>) => void;
  /** `menu(_:didRenameItemAt:to:)`: the list renamed an item in editing mode, already saved to its cache. */
  menuDidRenameItem?: (menu: Object, indexPath: CYLIndexPath, title: string) => void;
  /** `menu(_:didTapClearButtonInSection:)`: a section header's clear button was tapped: clear the section's data. */
  menuDidTapClearButtonInSection?: (menu: Object, section: number) => void;
}

/** The iOS defaults of the optional data source methods, for a data source that does not implement them. */
export class CYLMenuDefaults {
  static isEnabled(source: CYLMenuDataSource, indexPath: CYLIndexPath): boolean {
    return source.menuItemIsEnabled ? source.menuItemIsEnabled(indexPath) : true;
  }

  static isExclusive(source: CYLMenuDataSource, indexPath: CYLIndexPath): boolean {
    return source.menuItemIsExclusive ? source.menuItemIsExclusive(indexPath) : false;
  }

  static isSelectable(source: CYLMenuDataSource, indexPath: CYLIndexPath): boolean {
    return source.menuItemIsSelectable ? source.menuItemIsSelectable(indexPath) : true;
  }

  static itemType(source: CYLMenuDataSource, indexPath: CYLIndexPath): CYLMenuItemType {
    return source.menuItemType ? source.menuItemType(indexPath) : CYLMenuItemType.tag;
  }

  static isDeletable(source: CYLMenuDataSource, indexPath: CYLIndexPath): boolean {
    return source.menuItemIsDeletable ? source.menuItemIsDeletable(indexPath) : false;
  }

  static showsMoreButton(source: CYLMenuDataSource, section: number): boolean {
    return source.menuShowsMoreButtonInSection ? source.menuShowsMoreButtonInSection(section) : false;
  }

  /** Whether the list may reorder items: the data source moves them. */
  static supportsMovingItems(source: CYLMenuDataSource): boolean {
    return source.menuMoveItem !== undefined;
  }

  /** Whether `menuShouldSelectItem` allows the selection (true when the delegate does not implement it). */
  static shouldSelect(delegate: CYLMenuDelegate | undefined, menu: Object, indexPath: CYLIndexPath): boolean {
    return delegate?.menuShouldSelectItem ? delegate.menuShouldSelectItem(menu, indexPath) : true;
  }
}
