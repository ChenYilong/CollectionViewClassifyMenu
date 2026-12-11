//
//  CYLClassifyMenuViewController.swift
//  http://cnblogs.com/ChenYilong/
//
//  Created by  https://github.com/ChenYilong  on 14-7-10.
//  Copyright (c)  http://weibo.com/luohanchenyilong/  . All rights reserved.
//  Translated from Objective-C to Swift (2026, docs/Swift-Migration.md).
//

import UIKit

/// The space between the classify menu's tags, points (Objective-C and Android `kTagCollectionViewCellsHorizonMargin`).
public let kTagCollectionViewCellsHorizonMargin: CGFloat = 12
/// The classify menu's leading inset, points (`kTagCollectionViewToLeftMargin`).
public let kTagCollectionViewToLeftMargin: CGFloat = 16
/// The classify menu's top inset, points (`kTagCollectionViewToTopMargin`).
public let kTagCollectionViewToTopMargin: CGFloat = 12
/// The classify menu's trailing inset, points (`kTagCollectionViewToRightMargin`).
public let kTagCollectionViewToRightMargin: CGFloat = 16
/// The classify menu's bottom inset, points (`kTagCollectionViewToBottomtMargin`, the original spelling).
public let kTagCollectionViewToBottomtMargin: CGFloat = 10

/**
 * A single-choice classify menu: sections of tags from `menuDataSource`, each folded to `defaultVisibleRows` rows
 * with a "more" button, an optional header above and footer below the tags in one scroll view. Taps are reported to
 * `menuDelegate`.
 */
@objc(CYLClassifyMenuViewController)
open class CYLClassifyMenuViewController: UIViewController, UICollectionViewDataSource,
                                          UICollectionViewDelegateFlowLayout, CYLFilterHeaderViewDelegate {

    private enum Metric {
        static let headerToCollectionViewMargin: CGFloat = 0
        static let cellsHorizontalMargin: CGFloat = kTagCollectionViewCellsHorizonMargin
        static let cellHeight: CGFloat = 30
        static let collectionViewToLeftMargin: CGFloat = kTagCollectionViewToLeftMargin
        static let collectionViewToTopMargin: CGFloat = kTagCollectionViewToTopMargin
        static let collectionViewToRightMargin: CGFloat = kTagCollectionViewToRightMargin
        static let collectionViewToBottomMargin: CGFloat = kTagCollectionViewToBottomtMargin
        static let cellButtonCenterToBorderMargin: CGFloat = 19
    }

    private static let cellIdentifier = "CellIdentifier"
    private static var tagStyle: CYLMenuStyle {
        CYLMenuStyle.classifyMenuTag()
    }
    private static let headerViewCellIdentifier = "HeaderViewCellIdentifier"
    private static let sectionTypeKey = "Type"
    private static let badgeValueKey = "BadgeValue"
    private static let badgeAttributesKey = "BadgeAttributes"
    private static let badgeLabelKey = "BadgeAccessibilityLabel"
    // Badged tags without an image: their badge sits above the title, so they set the row height.
    private var badgedTitleOnlyItems: [NSDictionary] = []

    // MARK: - API

    /**
     * The menu's sections and tags.
     */
    @objc open weak var menuDataSource: CYLMenuDataSource?

    /**
     * Receives the taps on tags.
     */
    @objc open weak var menuDelegate: CYLMenuDelegate?

    /**
     * A view above the tags, in the same scroll view.
     */
    @objc open var menuHeaderView: UIView?

    /**
     * A view below the tags, in the same scroll view, e.g. the results of the selected tag. It is as
     * wide as the menu; its height is its Auto Layout fitting height (or its frame height without
     * constraints). Call -updateMenuLayout after its content changes.
     */
    @objc open var menuFooterView: UIView? {
        willSet {
            if menuFooterView !== newValue {
                menuFooterView?.removeFromSuperview()
            }
        }
        didSet {
            updateMenuLayout()
        }
    }

    /**
     * The tag shown as selected (single choice), or nil. Taps are reported to the menu delegate and do
     * not change it: set it from -menu:didSelectItemAtIndexPath:.
     */
    @objc open var selectedIndexPath: IndexPath? {
        didSet {
            guard isViewLoaded else {
                return
            }
            for indexPath in collectionView?.indexPathsForVisibleItems ?? [] {
                if let cell = collectionView?.cellForItem(at: indexPath) as? CYLCollectionViewCell {
                    updateSelection(of: cell, at: indexPath)
                }
            }
        }
    }

    private var defaultVisibleRowsStorage: UInt = 0

    /**
     * The rows each section shows before its "more" button (at least 1, the default).
     */
    @objc open var defaultVisibleRows: UInt {
        get {
            defaultVisibleRowsStorage == 0 ? 1 : defaultVisibleRowsStorage
        }
        set {
            defaultVisibleRowsStorage = max(1, newValue)
            if isViewLoaded {
                updateMoreButtons(defaultRowsCount: defaultVisibleRowsStorage)
                collectionView?.reloadData()
                updateViewHeight()
            }
        }
    }

    // MARK: - State
    //
    // The state keeps its Objective-C names and Foundation types as @objc members: the core's Objective-C tests
    // (CYLCollectionViewClassifyMenuLayoutTests) read and replace it through key-value coding.

    @objc private var collectionView: UICollectionView!
    private var backgroundView: UIScrollView!
    /// Where the tags are in `backgroundView`'s content: the whole height of the collection view's content (issue #9).
    /// The collection view itself covers only the part of it near the visible area ("window"), so UIKit makes cells
    /// only for the tags near the screen and reuses them while the menu scrolls.
    private var collectionContentFrame: CGRect = .zero
    private var calculatedCollectionWidth: CGFloat = 0

    /**
     * The sections as dictionaries: `Type` (the title) and `kDataSourceSectionKey` (the items, each a dictionary with
     * `kDataSourceCellTextKey` and, when it has one, `kDataSourceCellPictureKey`).
     */
    @objc private var dataSource: NSArray = [] {
        didSet {
            sectionItems = (dataSource as? [Any] ?? []).map { items(of: $0) }
            // The measured sizes belong to the old items: the widths are kept by the item dictionaries' addresses, which
            // a new dictionary can get once the old ones are freed, and the row height depends on the items' badges
            // (PR #74 review, third round).
            measuredStyle = nil
            measuredCellHeight = nil
            measuredWidths = [:]
        }
    }

    /// Each section's items, bridged once when `dataSource` is set. Issue #9: bridging the section's NSArray checks
    /// every item, and UIKit asks for each tag's size and count, so expanding 10 sections of 1,000 tags bridged
    /// 1,000 items for every tag (2.6 s on the main thread).
    private var sectionItems: [[NSDictionary]] = []

    /**
     * The expanded sections (NSNumber).
     */
    @objc private var expandSectionArray: NSMutableArray = []

    private var moreButtonHiddenStorage: NSMutableArray?
    private var firstRowCellCountStorage: NSMutableArray?
    private var rowsCountStorage: NSArray?
    private var cellsCountPerRowStorage: NSArray?

    /**
     * Per section: whether the "more" button is hidden (NSNumber); nil recomputes it.
     */
    @objc private var collectionHeaderMoreBtnHideBoolArray: NSMutableArray! {
        get {
            if let moreButtonHiddenStorage {
                return moreButtonHiddenStorage
            }
            let values = NSMutableArray(array: Array(repeating: NSNumber(value: true), count: dataSource.count))
            moreButtonHiddenStorage = values
            return values
        }
        set {
            moreButtonHiddenStorage = newValue
        }
    }

    /**
     * Sizes measured once per layout pass (issue #9), cleared by `clearLayoutCaches()`: the tag style, the row height
     * and each tag's width (unclamped, by tag) in the data source's current dictionaries.
     */
    private var measuredStyle: CYLMenuStyle?
    private var measuredCellHeight: CGFloat?
    private var measuredWidths: [ObjectIdentifier: CGFloat] = [:]
    /// How many titles were measured since the menu was made (not reset): the tests check that a tag is measured
    /// once, not once per size request (issue #9; read through key-value coding).
    @objc private var titleMeasurementCount = 0

    /**
     * Per section: the tags shown while folded (NSNumber); nil recomputes the first row's count.
     */
    @objc private var firstRowCellCountArray: NSMutableArray! {
        get {
            if let firstRowCellCountStorage {
                return firstRowCellCountStorage
            }
            let values = NSMutableArray()
            for section in dataSource {
                values.add(NSNumber(value: cellsInPerRow(items: items(of: section)).first ?? 0))
            }
            firstRowCellCountStorage = values
            return values
        }
        set {
            firstRowCellCountStorage = newValue
        }
    }

    /**
     * Per section: its number of rows (NSNumber); nil recomputes it.
     */
    @objc private var rowsCountPerSection: NSArray! {
        get {
            if let rowsCountStorage {
                return rowsCountStorage
            }
            let values = (cellsCountArrayPerRowInSections as? [NSArray] ?? []).map { NSNumber(value: $0.count) } as NSArray
            rowsCountStorage = values
            return values
        }
        set {
            rowsCountStorage = newValue
        }
    }

    /**
     * Per section: the number of tags in each row (arrays of NSNumber); nil recomputes it.
     */
    @objc private var cellsCountArrayPerRowInSections: NSArray! {
        get {
            if let cellsCountPerRowStorage {
                return cellsCountPerRowStorage
            }
            let values = NSMutableArray()
            for section in dataSource {
                values.add(cellsInPerRow(items: items(of: section)).map { NSNumber(value: $0) })
            }
            cellsCountPerRowStorage = values
            return values
        }
        set {
            cellsCountPerRowStorage = newValue
        }
    }

    // MARK: - Initializers

    /**
     * A menu without a nib (as Objective-C's `-init` → `-initWithNibName:nil bundle:nil`).
     */
    public convenience init() {
        self.init(nibName: nil, bundle: nil)
    }

    // MARK: - Life cycle

    open override func viewDidLoad() {
        super.viewDidLoad()
        // The navigation item's title, not `title`: in a tab bar, `title` would replace the tab's own title.
        navigationItem.title = CYLMenuLocalizedString("CYLMenuTitle")
        let backgroundView = CYLMenuScrollView(frame: view.bounds)
        backgroundView.didLayout = { [weak self] in self?.updateCollectionWindow() }
        backgroundView.showsVerticalScrollIndicator = false
        backgroundView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backgroundView.alwaysBounceVertical = true
        backgroundView.backgroundColor = UIColor(red: 252 / 255, green: 252 / 255, blue: 252 / 255, alpha: 2)
        view.addSubview(backgroundView)
        self.backgroundView = backgroundView
        // The scroll moments exist before any tag listens (CYLTagButton+ScrollPause.swift).
        backgroundView.cylStartScrollMoments(for: self)
        // VoiceOver and Switch Control move through the tags one by one; the menu follows them (see the method).
        NotificationCenter.default.addObserver(self, selector: #selector(accessibilityFocusDidMove(_:)),
                                               name: UIAccessibility.elementFocusedNotification, object: nil)

        initData()
        addCollectionView()
        updateMoreButtons(defaultRowsCount: defaultVisibleRows)
        if let menuHeaderView {
            backgroundView.addSubview(menuHeaderView)
        }
        if let menuFooterView {
            backgroundView.addSubview(menuFooterView)
        }
        view.backgroundColor = .blue
    }

    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        backgroundView?.isScrollEnabled = true
        updateViewHeight()
    }

    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.preferredContentSizeCategory != traitCollection.preferredContentSizeCategory
            || previousTraitCollection?.legibilityWeight != traitCollection.legibilityWeight {
            // Text size or Bold Text changed: measure every tag again on the next layout pass.
            calculatedCollectionWidth = 0
            view.setNeedsLayout()
        }
    }

    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // The header is as wide as the menu, whatever width it was made with (issue #7: a header made with the screen's
        // width ran off a narrower menu, e.g. on a 3.5-inch screen or in a split view).
        if let header = menuHeaderView, let backgroundView, backgroundView.bounds.width > 0,
           header.frame.width != backgroundView.bounds.width {
            header.frame.size.width = backgroundView.bounds.width
            header.layoutIfNeeded()
        }
        let width = collectionView?.bounds.width ?? 0
        if width > 0 && width != calculatedCollectionWidth {
            calculatedCollectionWidth = width
            clearLayoutCaches()
            updateMoreButtons(defaultRowsCount: defaultVisibleRows)
            collectionView?.reloadData()
            updateViewHeight()
        }
    }

    /**
     * Reads the sections and tags from the data source again and folds every section.
     */
    @objc open func reloadMenuData() {
        initData()
        if isViewLoaded {
            expandSectionArray = []
            updateMoreButtons(defaultRowsCount: defaultVisibleRows)
            collectionView?.reloadData()
            updateViewHeight()
        }
    }

    /**
     * Lays the tags, the header and the footer out again, e.g. after the footer's content changed.
     */
    @objc open func updateMenuLayout() {
        if isViewLoaded {
            updateViewHeight()
        }
    }

    // MARK: - UICollectionViewDataSource

    open func numberOfSections(in collectionView: UICollectionView) -> Int {
        dataSource.count
    }

    open func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        numberOfVisibleItems(inSection: section)
    }

    open func collectionView(_ collectionView: UICollectionView,
                             cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let reused = collectionView.dequeueReusableCell(withReuseIdentifier: Self.cellIdentifier, for: indexPath)
        guard let cell = reused as? CYLCollectionViewCell else {
            return reused
        }
        let button = cell.button
        let item = items(inSection: indexPath.section)[indexPath.row]
        let text = item[kDataSourceCellTextKey] as? String
        // A CYLTagButton: its style (CYLMenuStyle.classifyMenuTag()) sets the font, the colors and the icon spacing.
        button.image = image(for: item)
        button.title = text
        // The attributes first: the badge is drawn when its value is set. A nil value clears a reused cell's badge.
        button.spokenBadge = item[Self.badgeLabelKey] as? String
        button.badgeAttributes = item[Self.badgeAttributesKey] as? [String: Any]
        button.badgeValue = item[Self.badgeValueKey] as? String
        button.addTarget(self, action: #selector(itemButtonClicked(_:)), for: .touchUpInside)
        button.section = indexPath.section
        button.row = indexPath.row
        updateSelection(of: cell, at: indexPath)
        return cell
    }

    open func collectionView(_ collectionView: UICollectionView,
                             viewForSupplementaryElementOfKind kind: String,
                             at indexPath: IndexPath) -> UICollectionReusableView {
        guard kind == UICollectionView.elementKindSectionHeader else {
            // Only headers have a size, so UIKit never asks for another kind.
            return UICollectionReusableView(frame: .zero)
        }
        let view = collectionView.dequeueReusableSupplementaryView(
            ofKind: kind, withReuseIdentifier: Self.headerViewCellIdentifier, for: indexPath)
        guard let header = view as? CYLFilterHeaderView else {
            return view
        }
        let section = indexPath.section
        let sectionTitle = (dataSource[section] as? NSDictionary)?[Self.sectionTypeKey] as? String
        header.moreButton.isHidden = (collectionHeaderMoreBtnHideBoolArray[section] as? NSNumber)?.boolValue ?? true
        header.delegate = self
        header.titleButton.tag = section
        header.moreButton.tag = section
        header.moreButton.isSelected = expandSectionArray.contains(NSNumber(value: section))
        // The title is a heading, not a control; the fold button names its section.
        header.titleButton.accessibilityTraits = .header
        header.moreButton.accessibilityHint = sectionTitle
        header.titleButton.title = sectionTitle
        header.titleButton.image = menuDataSource?.menuImage?(forSection: section)
        return header
    }

    // MARK: - UICollectionViewDelegate

    open func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        menuDelegate?.menu?(self, didSelectItemAt: indexPath)
    }

    // MARK: - CYLFilterHeaderViewDelegate

    open func filterHeaderView(_ headerView: CYLFilterHeaderView, didTapMoreButton sender: CYLRightImageButton) {
        sender.isSelected.toggle()
        setSection(sender.tag, expanded: sender.isSelected)
    }

    // MARK: - Sections (Android `numberOfVisibleItemsInSection` / `setSectionExpanded`)

    /**
     * The number of items a section shows now: its first row, or all of its items when it is expanded.
     */
    @objc(numberOfVisibleItemsInSection:)
    open func numberOfVisibleItems(inSection section: Int) -> Int {
        guard section >= 0, section < dataSource.count else {
            return 0
        }
        if expandSectionArray.contains(NSNumber(value: section)) {
            return items(inSection: section).count
        }
        return (firstRowCellCountArray[section] as? NSNumber)?.intValue ?? 0
    }

    /**
     * Expands or folds a section, as its More button does, and resizes the menu.
     */
    @objc(setSection:expanded:)
    open func setSection(_ section: Int, expanded: Bool) {
        guard section >= 0, section < dataSource.count else {
            return
        }
        let key = NSNumber(value: section)
        if expanded {
            if !expandSectionArray.contains(key) {
                expandSectionArray.add(key)
            }
        } else {
            expandSectionArray.remove(key)
        }
        guard let collectionView = self.collectionView else {
            return
        }
        collectionView.performBatchUpdates({
            collectionView.reloadSections(IndexSet(integer: section))
        }, completion: { [weak self] _ in
            // The batch update has laid the tags out already: only resize (issue #9: expanding 10 sections of 1,000
            // tags measured every tag again 11 times).
            self?.updateViewHeight(relayout: false)
        })
    }

    // MARK: - UICollectionViewDelegateFlowLayout (left-aligned layout)

    open func collectionView(_ collectionView: UICollectionView,
                             layout collectionViewLayout: UICollectionViewLayout,
                             sizeForItemAt indexPath: IndexPath) -> CGSize {
        let item = items(inSection: indexPath.section)[indexPath.row]
        return CGSize(width: cellWidth(for: item), height: cellHeight())
    }

    open func collectionView(_ collectionView: UICollectionView,
                             layout collectionViewLayout: UICollectionViewLayout,
                             minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        Metric.cellsHorizontalMargin
    }

    open func collectionView(_ collectionView: UICollectionView,
                             layout collectionViewLayout: UICollectionViewLayout,
                             referenceSizeForHeaderInSection section: Int) -> CGSize {
        CGSize(width: max(0, collectionView.bounds.width - 50), height: 38)
    }

    open func collectionView(_ collectionView: UICollectionView,
                             layout collectionViewLayout: UICollectionViewLayout,
                             insetForSectionAt section: Int) -> UIEdgeInsets {
        UIEdgeInsets(top: Metric.collectionViewToTopMargin, left: Metric.collectionViewToLeftMargin,
                     bottom: Metric.collectionViewToBottomMargin, right: Metric.collectionViewToRightMargin)
    }

    // MARK: - Actions

    @objc private func itemButtonClicked(_ button: CYLIndexPathButton) {
        let indexPath = IndexPath(item: button.row, section: button.section)
        collectionView(collectionView, didSelectItemAt: indexPath)
    }

    // MARK: - Data

    private func initData() {
        clearLayoutCaches()
        let sections = NSMutableArray()
        if let source = menuDataSource {
            for section in 0..<source.numberOfSectionsInMenu() {
                let items = NSMutableArray()
                for item in 0..<source.menuNumberOfItems(inSection: section) {
                    let indexPath = IndexPath(item: item, section: section)
                    let entry = NSMutableDictionary(object: source.menuTitleForItem(at: indexPath),
                                                    forKey: kDataSourceCellTextKey as NSString)
                    if let image = source.menuImageForItem?(at: indexPath) {
                        entry[kDataSourceCellPictureKey] = image
                    }
                    if let value = source.menuBadgeValueForItem?(at: indexPath) {
                        entry[Self.badgeValueKey] = value
                        entry[Self.badgeAttributesKey] = source.menuBadgeAttributesForItem?(at: indexPath)
                        entry[Self.badgeLabelKey] = source.menuBadgeAccessibilityLabelForItem?(at: indexPath)
                    }
                    items.add(entry)
                }
                sections.add([Self.sectionTypeKey: source.menuTitle(forSection: section), kDataSourceSectionKey: items])
            }
        }
        dataSource = sections
        badgedTitleOnlyItems = (sections as? [Any] ?? []).flatMap { items(of: $0) }
            .filter { $0[Self.badgeValueKey] != nil && image(for: $0) == nil }
    }

    /**
     * The room the item's badge needs beside its content, zero without a badge.
     */
    private func badgeSpace(for item: NSDictionary) -> CGSize {
        guard let value = item[Self.badgeValueKey] as? String else {
            return .zero
        }
        return CYLTagButton.titleBadgeSpace(value: value, attributes: item[Self.badgeAttributesKey] as? [String: Any])
    }

    private func clearLayoutCaches() {
        firstRowCellCountArray = nil
        collectionHeaderMoreBtnHideBoolArray = nil
        rowsCountPerSection = nil
        cellsCountArrayPerRowInSections = nil
        measuredStyle = nil
        measuredCellHeight = nil
        measuredWidths = [:]
    }

    private func items(of section: Any) -> [NSDictionary] {
        ((section as? NSDictionary)?[kDataSourceSectionKey] as? NSArray) as? [NSDictionary] ?? []
    }

    /// The items of `section`, from the cache `dataSource` fills.
    private func items(inSection section: Int) -> [NSDictionary] {
        section >= 0 && section < sectionItems.count ? sectionItems[section] : []
    }

    /**
     * The item's image: a UIImage from -menuImageForItemAtIndexPath:, or the bundled default for legacy dictionaries
     * that store a non-empty string.
     */
    private func image(for item: NSDictionary) -> UIImage? {
        let picture = item[kDataSourceCellPictureKey]
        if let image = picture as? UIImage {
            return image
        }
        if let name = picture as? String, !name.isEmpty {
            return CYLMenuResources.image(named: "home_btn_shrink")
        }
        return nil
    }

    // MARK: - Layout

    private func addCollectionView() {
        let frame = CGRect(x: 0, y: (menuHeaderView?.frame.height ?? 0) + Metric.headerToCollectionViewMargin,
                           width: view.bounds.width, height: max(0, view.bounds.height - 40))
        let collectionView = UICollectionView(frame: frame, collectionViewLayout: CYLCollectionViewLeftAlignedLayout())
        collectionView.autoresizingMask = .flexibleWidth
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.backgroundColor = .white
        collectionView.register(CYLCollectionViewCell.self, forCellWithReuseIdentifier: Self.cellIdentifier)
        collectionView.allowsMultipleSelection = true
        collectionView.register(CYLFilterHeaderView.self,
                                forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
                                withReuseIdentifier: Self.headerViewCellIdentifier)
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.contentInset = UIEdgeInsets(top: 15, left: 0, bottom: 0, right: 0)
        collectionView.scrollsToTop = false
        collectionView.isScrollEnabled = false
        backgroundView.addSubview(collectionView)
        self.collectionView = collectionView
    }

    /// Resizes the collection view and the scroll view to the tags' height. `relayout` lays the tags out first; a
    /// batch update's completion passes false, as the batch update has laid them out.
    private func updateViewHeight(relayout: Bool = true) {
        // Objective-C sent these to nil before the view was loaded; the same calls do nothing here.
        guard let collectionView, let backgroundView else {
            return
        }
        if relayout {
            collectionView.collectionViewLayout.invalidateLayout()
            collectionView.collectionViewLayout.prepare()
        }
        // 仅修改self.collectionView的高度,xyw值不变 / Change only the collection view's height (its content's
        // frame in the scroll view; the collection view covers the visible part of it, updateCollectionWindow()).
        var frame = collectionView.frame
        frame.origin.y = collectionContentFrame == .zero ? frame.origin.y : collectionContentFrame.origin.y
        frame.size.height = collectionView.contentSize.height + Metric.collectionViewToTopMargin
            + Metric.collectionViewToBottomMargin
        collectionContentFrame = frame
        let footerHeight = layoutFooter(belowY: frame.maxY)
        backgroundView.contentSize = CGSize(
            width: backgroundView.bounds.width,
            height: collectionView.contentSize.height + (menuHeaderView?.frame.height ?? 0)
                + Metric.collectionViewToTopMargin + Metric.collectionViewToBottomMargin + footerHeight + 64)
        updateCollectionWindow()
    }

    /**
     * Issue #9 (view reuse): places the collection view over the part of its content that is on screen, plus half a
     * screen above and below, and scrolls its content to match. The tags keep their places in `backgroundView`; only the
     * cells near the screen exist (10,000 tags no longer make 10,000 cells).
     */
    private func updateCollectionWindow() {
        guard let collectionView, let backgroundView, collectionContentFrame != .zero else {
            return
        }
        let content = collectionContentFrame
        let visible = backgroundView.bounds
        let margin = visible.height / 2
        let top = min(content.maxY, max(content.minY, visible.minY - margin))
        let bottom = max(top, min(content.maxY, visible.maxY + margin))
        // The width follows the scroll view (the collection view was as wide as it, autoresizing), so a width change
        // still reaches viewDidLayoutSubviews.
        let width = max(0, visible.width - content.minX)
        collectionContentFrame.size.width = width
        let window = CGRect(x: content.minX, y: top, width: width, height: bottom - top)
        isPlacingCollectionWindow = true
        defer { isPlacingCollectionWindow = false }
        if collectionView.frame != window {
            collectionView.frame = window
        }
        let offset = CGPoint(x: collectionView.contentOffset.x, y: top - content.minY - collectionView.adjustedContentInset.top)
        if collectionView.contentOffset != offset {
            collectionView.contentOffset = offset
        }
        placedCollectionOffsetY = offset.y
        placedCollectionWindow = collectionView.frame
    }

    /// True while `updateCollectionWindow()` moves the collection view itself.
    private var isPlacingCollectionWindow = false
    /// Where `updateCollectionWindow()` last put the collection view's content; nil before the first placement.
    private var placedCollectionOffsetY: CGFloat?
    /// The frame `updateCollectionWindow()` last gave the collection view. A collection view with another frame was
    /// resized by someone else (the core's layout tests do), so it is not the menu's window and is left alone.
    private var placedCollectionWindow: CGRect = .null

    /**
     * Something scrolled the collection view itself (`scrollToItem`, VoiceOver or keyboard focus moving past the last
     * cell of the window): the menu's scroll view takes the same distance and the window is placed again, so the tags
     * stay where the menu draws them (PR #74 review, third round).
     */
    open func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView === collectionView, !isPlacingCollectionWindow, let backgroundView,
              let placed = placedCollectionOffsetY, scrollView.frame == placedCollectionWindow else {
            return
        }
        let distance = scrollView.contentOffset.y - placed
        guard abs(distance) > 0.5 else {
            return
        }
        let lowest = -backgroundView.adjustedContentInset.top
        let highest = max(lowest, backgroundView.contentSize.height - backgroundView.bounds.height
                                  + backgroundView.adjustedContentInset.bottom)
        var target = backgroundView.contentOffset
        target.y = min(highest, max(lowest, target.y + distance))
        if backgroundView.contentOffset != target {
            backgroundView.contentOffset = target
        }
        updateCollectionWindow()
    }

    /**
     * An assistive technology (VoiceOver or Switch Control) moved its focus to a tag. Only the tags near the screen
     * have a cell, so when the focused tag is not fully on screen the menu scrolls until it is, and places the window
     * again. The window reaches half a screen past the screen, so the next tag has a cell before the focus reaches the
     * window's end, and the focus does not jump from the window's last tag to the footer. A tag that is fully on screen
     * moves nothing, so the content does not shift under a finger that explores it (PR #74 review, third round).
     */
    @objc private func accessibilityFocusDidMove(_ notification: Notification) {
        guard let collectionView, let backgroundView, collectionView.frame == placedCollectionWindow,
              let focused = focusedView(of: notification), focused.isDescendant(of: collectionView) else {
            return
        }
        let wanted = focused.convert(focused.bounds, to: backgroundView)
        let visible = backgroundView.bounds.inset(by: backgroundView.adjustedContentInset)
        var target = backgroundView.contentOffset
        if wanted.minY < visible.minY {
            target.y -= visible.minY - wanted.minY
        } else if wanted.maxY > visible.maxY {
            target.y += wanted.maxY - visible.maxY
        } else {
            return
        }
        let lowest = -backgroundView.adjustedContentInset.top
        let highest = max(lowest, backgroundView.contentSize.height - backgroundView.bounds.height
                                  + backgroundView.adjustedContentInset.bottom)
        target.y = min(highest, max(lowest, target.y))
        guard abs(backgroundView.contentOffset.y - target.y) > 0.5 else {
            return
        }
        backgroundView.contentOffset = target
        updateCollectionWindow()
    }

    /// The view an accessibility focus notification names, or the view that contains its element.
    private func focusedView(of notification: Notification) -> UIView? {
        var element = notification.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject
        for _ in 0..<8 {
            if let view = element as? UIView {
                return view
            }
            element = (element as? UIAccessibilityElement)?.accessibilityContainer as? NSObject
        }
        return nil
    }

    /**
     * Places the footer at `y`, as wide as the menu, and returns its height.
     */
    private func layoutFooter(belowY y: CGFloat) -> CGFloat {
        guard let footer = menuFooterView, let backgroundView, backgroundView.bounds.width > 0 else {
            // Not laid out yet: viewDidLoad and the first layout pass place it.
            return 0
        }
        if footer.superview !== backgroundView {
            backgroundView.addSubview(footer)
        }
        let width = backgroundView.bounds.width
        var height = footer.frame.height
        if !footer.constraints.isEmpty || !footer.subviews.isEmpty {
            let fitting = footer.systemLayoutSizeFitting(
                CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
            if fitting.height > 0 {
                height = fitting.height
            }
        }
        footer.translatesAutoresizingMaskIntoConstraints = true
        footer.frame = CGRect(x: 0, y: y, width: width, height: ceil(height))
        return footer.frame.height
    }

    /**
     * Shows each section's "more" button when it has more rows than `defaultRowsCount`, and folds it to those rows.
     * Objective-C name kept for the core's tests, which call it.
     */
    @objc(cyl_judgeMoreButtonShowWhenDefaultRowsCount:)
    private func updateMoreButtons(defaultRowsCount: UInt) {
        let limit = Int(defaultRowsCount)
        let hidden = collectionHeaderMoreBtnHideBoolArray ?? NSMutableArray()
        for (section, rows) in (rowsCountPerSection ?? []).enumerated() where section < hidden.count {
            hidden[section] = NSNumber(value: ((rows as? NSNumber)?.intValue ?? 0) <= limit)
        }
        let counts = firstRowCellCountArray ?? NSMutableArray()
        for (section, cellsPerRow) in (cellsCountArrayPerRowInSections ?? []).enumerated() where section < counts.count {
            let perRow = (cellsPerRow as? [NSNumber] ?? []).map(\.intValue)
            counts[section] = NSNumber(value: perRow.prefix(limit).reduce(0, +))
        }
    }

    private func updateSelection(of cell: CYLCollectionViewCell, at indexPath: IndexPath) {
        let selected = selectedIndexPath == indexPath
        cell.button.isSelected = selected
        cell.button.accessibilityTraits = selected ? [.button, .selected] : .button
    }

    private func cellsInPerRow(items: [NSDictionary]) -> [Int] {
        let availableWidth = max(0, (collectionView?.bounds.width ?? 0) - Metric.collectionViewToLeftMargin
                                    - Metric.collectionViewToRightMargin)
        var usedWidth: CGFloat = 0
        var count = 0
        var cellCounts: [Int] = []
        for item in items {
            let width = cellWidth(for: item)
            if count > 0 && usedWidth + Metric.cellsHorizontalMargin + width > availableWidth {
                cellCounts.append(count)
                count = 0
                usedWidth = 0
            }
            usedWidth += (count > 0 ? Metric.cellsHorizontalMargin : 0) + width
            count += 1
        }
        if count > 0 {
            cellCounts.append(count)
        }
        return cellCounts
    }

    /**
     * The tags' title font, as the tags draw it (`CYLMenuStyle.classifyMenuTag()`, Bold Text and Dynamic Type included),
     * so a measured cell fits its title.
     */
    private func tagFont() -> UIFont {
        style().titleFont(for: .normal, traitCollection: collectionView?.traitCollection ?? traitCollection)
    }

    /**
     * The tag style of this layout pass: `CYLMenuStyle.classifyMenuTag()` builds a new style on each call, so it is
     * built once until the caches are cleared (issue #9).
     */
    private func style() -> CYLMenuStyle {
        if let measuredStyle {
            return measuredStyle
        }
        let style = Self.tagStyle
        measuredStyle = style
        return style
    }

    /**
     * One height for every row, tall enough for each badge above its title. Computed once until the caches are cleared
     * (data, width or text size changed), as Android's CYLClassifyMenu does in one measure pass: the flow layout asks
     * for every tag's size, and computing it per tag went over every badged tag each time (issue #9).
     */
    private func cellHeight() -> CGFloat {
        if let measuredCellHeight {
            return measuredCellHeight
        }
        let traits = collectionView?.traitCollection ?? traitCollection
        let base = CYLTagMetrics.tagHeight(for: tagFont(), minimumHeight: Metric.cellHeight)
        let height = badgedTitleOnlyItems.reduce(base) { height, item in
            max(height, CYLTagButton.heightWithTitleBadge(
                badgeSpace(for: item), base: base, title: item[kDataSourceCellTextKey] as? String ?? "",
                titleWidth: .greatestFiniteMagnitude, style: style(), traitCollection: traits))
        }
        measuredCellHeight = height
        return height
    }

    /**
     * The tag's width, at most the menu's: its title is measured once until the caches are cleared (issue #9).
     */
    private func cellWidth(for item: NSDictionary) -> CGFloat {
        let key = ObjectIdentifier(item)
        let width: CGFloat
        if let measured = measuredWidths[key] {
            width = measured
        } else {
            let text = item[kDataSourceCellTextKey] as? String ?? ""
            let size = (text as NSString).size(withAttributes: [.font: tagFont()])
            titleMeasurementCount += 1
            let margin = image(for: item) != nil ? Metric.cellButtonCenterToBorderMargin * 2
                                                 : Metric.cellButtonCenterToBorderMargin
            width = ceil(size.width) + margin + badgeSpace(for: item).width
            measuredWidths[key] = width
        }
        let limitWidth = max(0, (collectionView?.bounds.width ?? 0) - Metric.collectionViewToLeftMargin
                                - Metric.collectionViewToRightMargin)
        return min(width, limitWidth)
    }
}

/**
 * The menu's scroll view: tells the menu after every layout pass (each scroll step lays it out), so the collection
 * view's window follows the visible area (issue #9).
 */
private final class CYLMenuScrollView: UIScrollView {
    var didLayout: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        didLayout?()
    }
}
