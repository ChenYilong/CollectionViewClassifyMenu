#import <XCTest/XCTest.h>
@import CollectionViewClassifyMenu;

// Core tests: they use the demo data (data.json of the host app) but no demo code. The demo app's own tests
// (CYLMainViewController, CYLDemoLocalizedString) are in CYLClassifyMenuDemoTests.swift.

/// data.json's sections, read directly (the demo's CYLDBManager is Swift and app code).
static NSArray<NSDictionary *> *CYLTestDataSource(void) {
    NSURL *url = [[NSBundle mainBundle] URLForResource:@"data.json" withExtension:nil];
    NSData *data = url ? [NSData dataWithContentsOfURL:url] : nil;
    NSArray *sections = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
    return [sections isKindOfClass:[NSArray class]] ? sections : @[];
}

/// Every item title of data.json, in order.
static NSArray<NSString *> *CYLTestAllTags(void) {
    NSMutableArray *tags = [NSMutableArray array];
    for (NSDictionary *section in CYLTestDataSource()) {
        for (NSDictionary *item in section[CYLMenuKeys.dataSourceSectionKey]) {
            [tags addObject:item[CYLMenuKeys.dataSourceCellTextKey]];
        }
    }
    return tags;
}

@interface CYLTestMenuSource : NSObject <CYLMenuDataSource, CYLMenuDelegate>
@property (nonatomic, copy) NSArray<NSArray<NSString *> *> *sections;
@property (nonatomic, copy) NSArray<NSIndexPath *> *confirmed;
@property (nonatomic, strong) NSIndexPath *lastSelection;
@end

@implementation CYLTestMenuSource
- (NSInteger)numberOfSectionsInMenu { return self.sections.count; }
- (NSInteger)menuNumberOfItemsInSection:(NSInteger)section { return self.sections[section].count; }
- (NSString *)menuTitleForSection:(NSInteger)section { return [NSString stringWithFormat:@"Section %ld", (long)section]; }
- (NSString *)menuTitleForItemAtIndexPath:(NSIndexPath *)indexPath { return self.sections[indexPath.section][indexPath.item]; }
- (BOOL)menuItemIsExclusiveAtIndexPath:(NSIndexPath *)indexPath { return indexPath.item == 0; }
- (void)menu:(id)menu didSelectItemAtIndexPath:(NSIndexPath *)indexPath { self.lastSelection = indexPath; }
- (void)menu:(id)menu didConfirmSelectedItems:(NSArray<NSIndexPath *> *)indexPaths { self.confirmed = indexPaths; }
@end

@interface CYLLayoutFixture : NSObject <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) NSArray<NSArray<NSString *> *> *sections;
@end

@implementation CYLLayoutFixture
- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    return self.sections.count;
}
- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.sections[section].count;
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"cell" forIndexPath:indexPath];
    cell.accessibilityLabel = self.sections[indexPath.section][indexPath.item];
    return cell;
}
- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    NSString *title = self.sections[indexPath.section][indexPath.item];
    CGFloat width = ceil([title sizeWithAttributes:@{NSFontAttributeName: [UIFont systemFontOfSize:16]}].width) + 16;
    return CGSizeMake(MIN(width, CGRectGetWidth(collectionView.bounds) - 32), 30);
}
- (UIEdgeInsets)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout insetForSectionAtIndex:(NSInteger)section {
    return UIEdgeInsetsMake(12, 16, 10, 16);
}
- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout minimumInteritemSpacingForSectionAtIndex:(NSInteger)section {
    return section == 0 ? 8 : 13;
}
@end

@interface CYLCollectionViewClassifyMenuLayoutTests : XCTestCase
@end

@interface UIViewController (CYLTesting)
- (void)cyl_judgeMoreButtonShowWhenDefaultRowsCount:(NSUInteger)defaultRowsCount;
@end

@implementation CYLCollectionViewClassifyMenuLayoutTests

- (void)testNamespacedCategoryMethodsAndClasses {
    NSArray *items = @[@"example"];
    NSDictionary *dictionary = @{@"key": @"value"};
    XCTAssertTrue([[items cyl_descriptionWithLocale:nil] containsString:@"example"]);
    XCTAssertTrue([[dictionary cyl_descriptionWithLocale:nil] containsString:@"value"]);
    XCTAssertEqual(NSClassFromString(@"CYLCollectionViewLeftAlignedLayout"), [CYLCollectionViewLeftAlignedLayout class]);
    XCTAssertEqual(NSClassFromString(@"CYLFilterBaseController"), [CYLFilterBaseController class]);
}

- (NSArray<NSArray<NSString *> *> *)longEmojiSections {
    NSMutableArray *sections = [NSMutableArray array];
    NSArray *source = CYLTestDataSource();
    XCTAssertGreaterThan(source.count, 0u);
    NSUInteger index = 0;
    for (NSDictionary *section in source) {
        NSMutableArray *titles = [NSMutableArray array];
        for (NSDictionary *item in section[CYLMenuKeys.dataSourceSectionKey]) {
            NSString *title = item[CYLMenuKeys.dataSourceCellTextKey];
            XCTAssertNotNil(title);
            [titles addObject:[title stringByAppendingString:index++ % 2 ? @" 🍜 长文字示例" : @" 🧑‍🍳✨ 很长的测试标签包含多个 emoji"]];
        }
        [sections addObject:titles];
    }
    NSArray *filterSections = @[@[@"全部", @"北京"], [@[@"全部"] arrayByAddingObjectsFromArray:CYLTestAllTags()]];
    for (NSArray *sourceSection in filterSections) {
        NSMutableArray *titles = [NSMutableArray array];
        for (NSString *title in sourceSection) {
            [titles addObject:[title stringByAppendingString:index++ % 2 ? @" 🌟 额外文本" : @" 🧑‍💻🍜 更长的筛选内容"]];
        }
        [sections addObject:titles];
    }
    return sections;
}

- (void)assertNoOverlaps:(UICollectionView *)collectionView fixture:(CYLLayoutFixture *)fixture {
    UICollectionViewLayout *layout = collectionView.collectionViewLayout;
    for (NSInteger section = 0; section < fixture.sections.count; section++) {
        id<UICollectionViewDelegateFlowLayout> delegate = (id<UICollectionViewDelegateFlowLayout>)collectionView.delegate;
        UIEdgeInsets inset = [delegate respondsToSelector:@selector(collectionView:layout:insetForSectionAtIndex:)]
            ? [delegate collectionView:collectionView layout:layout insetForSectionAtIndex:section]
            : ((UICollectionViewFlowLayout *)layout).sectionInset;
        UICollectionViewLayoutAttributes *previous = nil;
        for (NSInteger item = 0; item < fixture.sections[section].count; item++) {
            NSIndexPath *indexPath = [NSIndexPath indexPathForItem:item inSection:section];
            UICollectionViewLayoutAttributes *attributes = [layout layoutAttributesForItemAtIndexPath:indexPath];
            XCTAssertNotNil(attributes, @"Missing attributes for %@", indexPath);
            if (!attributes) continue;
            XCTAssertGreaterThan(CGRectGetWidth(attributes.frame), 0);
            XCTAssertLessThanOrEqual(CGRectGetMaxX(attributes.frame), CGRectGetWidth(collectionView.bounds) - inset.right + 0.01);
            if (previous) {
                XCTAssertFalse(CGRectIntersectsRect(previous.frame, attributes.frame), @"Overlapping items %@ and %@", previous.indexPath, indexPath);
            }
            CGRect frame = attributes.frame;
            attributes.frame = CGRectZero;
            XCTAssertTrue(CGRectEqualToRect([layout layoutAttributesForItemAtIndexPath:indexPath].frame, frame));
            previous = [layout layoutAttributesForItemAtIndexPath:indexPath];
        }
    }
}

- (void)assertVisibleCells:(UICollectionView *)collectionView fixture:(CYLLayoutFixture *)fixture buttonKey:(NSString *)buttonKey {
    NSArray<NSIndexPath *> *visible = collectionView.indexPathsForVisibleItems;
    XCTAssertGreaterThan(visible.count, 0u);
    for (NSIndexPath *indexPath in visible) {
        UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:indexPath];
        CYLTagButton *button = [cell valueForKey:buttonKey];
        [cell layoutIfNeeded];
        XCTAssertTrue([button isKindOfClass:[CYLTagButton class]], @"Every tag is a CYLTagButton");
        XCTAssertEqualObjects(button.title, fixture.sections[indexPath.section][indexPath.item]);
        XCTAssertEqualWithAccuracy(CGRectGetWidth(button.frame), CGRectGetWidth(cell.contentView.bounds), 0.1);
        XCTAssertEqualWithAccuracy(CGRectGetHeight(button.frame), CGRectGetHeight(cell.contentView.bounds), 0.1);
    }
}

- (void)scrollAndCheck:(UICollectionView *)collectionView fixture:(CYLLayoutFixture *)fixture buttonKey:(NSString *)buttonKey {
    CGFloat maxY = MAX(0, collectionView.contentSize.height - CGRectGetHeight(collectionView.bounds));
    for (CGFloat y = 0; y <= maxY; y += 180) {
        [collectionView setContentOffset:CGPointMake(0, y) animated:NO];
        [collectionView layoutIfNeeded];
        [self assertVisibleCells:collectionView fixture:fixture buttonKey:buttonKey];
        [self assertNoOverlaps:collectionView fixture:fixture];
    }
    [collectionView setContentOffset:CGPointZero animated:NO];
    [collectionView layoutIfNeeded];
    [self assertVisibleCells:collectionView fixture:fixture buttonKey:buttonKey];
}

- (void)testLongEmojiTitlesRemainSeparatedAfterReloadAndScrolling {
    CYLLayoutFixture *fixture = [[CYLLayoutFixture alloc] init];
    fixture.sections = [self longEmojiSections];
    XCTAssertGreaterThan(fixture.sections.count, 1u);
    CYLCollectionViewLeftAlignedLayout *layout = [[CYLCollectionViewLeftAlignedLayout alloc] init];
    UICollectionView *collectionView = [[UICollectionView alloc] initWithFrame:CGRectMake(0, 0, 320, 240) collectionViewLayout:layout];
    collectionView.dataSource = fixture;
    collectionView.delegate = fixture;
    [collectionView registerClass:[UICollectionViewCell class] forCellWithReuseIdentifier:@"cell"];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    UIViewController *controller = [[UIViewController alloc] init];
    window.rootViewController = controller;
    [controller.view addSubview:collectionView];
    [window makeKeyAndVisible];

    for (NSNumber *width in @[@320, @390, @320]) {
        collectionView.frame = CGRectMake(0, 0, width.doubleValue, 240);
        [layout invalidateLayout];
        [collectionView reloadData];
        [collectionView layoutIfNeeded];
        [self assertNoOverlaps:collectionView fixture:fixture];
        CGFloat maxY = MAX(0, collectionView.contentSize.height - CGRectGetHeight(collectionView.bounds));
        for (CGFloat y = 0; y <= maxY; y += 180) {
            [collectionView setContentOffset:CGPointMake(0, y) animated:NO];
            [collectionView layoutIfNeeded];
            [self assertNoOverlaps:collectionView fixture:fixture];
        }
        [collectionView setContentOffset:CGPointZero animated:NO];
        [collectionView layoutIfNeeded];
        [self assertNoOverlaps:collectionView fixture:fixture];
    }
    window.hidden = YES;
}

- (void)testRealMenuControllersWithLongEmojiData {
    NSArray *source = CYLTestDataSource();
    XCTAssertGreaterThan(source.count, 0u);
    NSMutableArray *menuData = [NSMutableArray array];
    NSMutableArray *menuTitles = [NSMutableArray array];
    NSMutableArray *expanded = [NSMutableArray array];
    for (NSDictionary *original in source) {
        NSMutableDictionary *section = [original mutableCopy];
        NSMutableArray *items = [NSMutableArray array];
        NSMutableArray *titles = [NSMutableArray array];
        for (NSDictionary *originalItem in original[CYLMenuKeys.dataSourceSectionKey]) {
            NSMutableDictionary *item = [originalItem mutableCopy];
            NSString *title = [item[CYLMenuKeys.dataSourceCellTextKey] stringByAppendingString:@" 🧑‍🍳✨ 更长的测试标签"];
            item[CYLMenuKeys.dataSourceCellTextKey] = title;
            [items addObject:item];
            [titles addObject:title];
        }
        section[CYLMenuKeys.dataSourceSectionKey] = items;
        [menuData addObject:section];
        [menuTitles addObject:titles];
        [expanded addObject:@(expanded.count)];
    }

    CYLTestMenuSource *menuSource = [[CYLTestMenuSource alloc] init];
    menuSource.sections = menuTitles;
    UIViewController *menu = [[NSClassFromString(@"CYLClassifyMenuViewController") alloc] init];
    [menu setValue:menuSource forKey:@"menuDataSource"];
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    window.rootViewController = menu;
    [window makeKeyAndVisible];
    [menu loadViewIfNeeded];
    [menu setValue:menuData forKey:@"dataSource"];
    [menu setValue:expanded forKey:@"expandSectionArray"];
    UICollectionView *menuCollection = [menu valueForKey:@"collectionView"];
    menuCollection.frame = CGRectMake(0, 0, 320, 240);
    [menuCollection reloadData];
    [menuCollection layoutIfNeeded];
    CYLLayoutFixture *fixture = [[CYLLayoutFixture alloc] init];
    fixture.sections = menuTitles;
    [self assertNoOverlaps:menuCollection fixture:fixture];
    [self scrollAndCheck:menuCollection fixture:fixture buttonKey:@"button"];

    // The demo app's header at this width: testDemoHeaderFitsANarrowScreen (CYLClassifyMenuDemoTests.swift).

    NSMutableArray *filterTitles = [NSMutableArray array];
    NSArray *filterSections = @[@[@"全部", @"北京"], [@[@"全部"] arrayByAddingObjectsFromArray:CYLTestAllTags()]];
    for (NSArray *original in filterSections) {
        NSMutableArray *titles = [NSMutableArray array];
        for (NSString *title in original) {
            [titles addObject:[title stringByAppendingString:@" 🧑‍💻🍜 长筛选文字"]];
        }
        [filterTitles addObject:titles];
    }
    CYLTestMenuSource *filterSource = [[CYLTestMenuSource alloc] init];
    filterSource.sections = filterTitles;
    CYLMultipleFilterController *filterController = [[CYLMultipleFilterController alloc] init];
    filterController.menuDataSource = filterSource;
    [filterController loadViewIfNeeded];
    window.rootViewController = filterController;
    UICollectionView *filterCollection = [filterController valueForKey:@"collectionView"];
    filterCollection.frame = CGRectMake(0, 0, 320, 240);
    [filterCollection reloadData];
    [filterCollection layoutIfNeeded];
    fixture.sections = filterTitles;
    [self assertNoOverlaps:filterCollection fixture:fixture];
    [self scrollAndCheck:filterCollection fixture:fixture buttonKey:@"titleButton"];
    NSIndexPath *selection = [NSIndexPath indexPathForItem:1 inSection:1];
    [filterCollection scrollToItemAtIndexPath:selection atScrollPosition:UICollectionViewScrollPositionCenteredVertically animated:NO];
    [filterCollection layoutIfNeeded];
    XCTAssertNotNil([filterCollection cellForItemAtIndexPath:selection]);
    [filterCollection.delegate collectionView:filterCollection didSelectItemAtIndexPath:selection];
    XCTAssertTrue([[filterController selectedIndexPaths] containsObject:selection]);
    [self scrollAndCheck:filterCollection fixture:fixture buttonKey:@"titleButton"];
    [filterCollection scrollToItemAtIndexPath:selection atScrollPosition:UICollectionViewScrollPositionCenteredVertically animated:NO];
    [filterCollection layoutIfNeeded];
    CYLTagButton *selectedButton = [[filterCollection cellForItemAtIndexPath:selection] valueForKey:@"titleButton"];
    XCTAssertNotNil(selectedButton);
    XCTAssertTrue(selectedButton.selected);
    window.hidden = YES;
}

- (void)testCollapsedRowsMatchMeasuredLongEmojiItems {
    NSArray *source = CYLTestDataSource();
    XCTAssertGreaterThan(source.count, 0u);
    NSMutableArray *menuData = [NSMutableArray array];
    for (NSDictionary *original in source) {
        NSMutableDictionary *section = [original mutableCopy];
        NSMutableArray *items = [NSMutableArray array];
        for (NSDictionary *originalItem in original[CYLMenuKeys.dataSourceSectionKey]) {
            NSMutableDictionary *item = [originalItem mutableCopy];
            item[CYLMenuKeys.dataSourceCellTextKey] = [item[CYLMenuKeys.dataSourceCellTextKey] stringByAppendingString:@" 🍜✨ 较长的标签"];
            [items addObject:item];
        }
        section[CYLMenuKeys.dataSourceSectionKey] = items;
        [menuData addObject:section];
    }
    UIViewController *menu = [[NSClassFromString(@"CYLClassifyMenuViewController") alloc] init];
    [menu loadViewIfNeeded];
    [menu setValue:menuData forKey:@"dataSource"];
    [menu setValue:nil forKey:@"firstRowCellCountArray"];
    [menu setValue:nil forKey:@"collectionHeaderMoreBtnHideBoolArray"];
    [menu setValue:nil forKey:@"rowsCountPerSection"];
    [menu setValue:nil forKey:@"cellsCountArrayPerRowInSections"];
    UICollectionView *collectionView = [menu valueForKey:@"collectionView"];
    collectionView.frame = CGRectMake(0, 0, 320, 240);
    [menu cyl_judgeMoreButtonShowWhenDefaultRowsCount:1];

    NSArray *actual = [menu valueForKey:@"firstRowCellCountArray"];
    id<UICollectionViewDelegateFlowLayout> delegate = (id<UICollectionViewDelegateFlowLayout>)collectionView.delegate;
    for (NSInteger section = 0; section < menuData.count; section++) {
        CGFloat used = 0;
        NSUInteger expected = 0;
        NSArray *items = menuData[section][CYLMenuKeys.dataSourceSectionKey];
        for (NSInteger item = 0; item < items.count; item++) {
            NSIndexPath *path = [NSIndexPath indexPathForItem:item inSection:section];
            CGFloat width = [delegate collectionView:collectionView layout:collectionView.collectionViewLayout sizeForItemAtIndexPath:path].width;
            CGFloat next = used + (expected ? 12 : 0) + width;
            if (expected && next > 320 - 32) break;
            used = next;
            expected++;
        }
        XCTAssertEqual([actual[section] unsignedIntegerValue], expected, @"Wrong collapsed count in section %ld", (long)section);
    }
}

// PR #74 review, third round: the measured widths are kept by the item dictionaries' addresses. A data source set
// directly (as these tests do) must forget them: here the same dictionary object comes back with a longer title, which
// stands for a new dictionary that got a freed one's address.
- (void)testReplacingTheDataSourceForgetsTheMeasuredWidths {
    NSDictionary *original = CYLTestDataSource().firstObject;
    NSMutableDictionary *item = [NSMutableDictionary dictionaryWithObject:@"短" forKey:CYLMenuKeys.dataSourceCellTextKey];
    NSMutableDictionary *section = [original mutableCopy];
    section[CYLMenuKeys.dataSourceSectionKey] = @[item];
    UIViewController *menu = [[NSClassFromString(@"CYLClassifyMenuViewController") alloc] init];
    [menu loadViewIfNeeded];
    UICollectionView *collectionView = [menu valueForKey:@"collectionView"];
    collectionView.frame = CGRectMake(0, 0, 320, 240);
    id<UICollectionViewDelegateFlowLayout> delegate = (id<UICollectionViewDelegateFlowLayout>)collectionView.delegate;
    NSIndexPath *path = [NSIndexPath indexPathForItem:0 inSection:0];

    [menu setValue:@[section] forKey:@"dataSource"];
    CGFloat shortWidth = [delegate collectionView:collectionView layout:collectionView.collectionViewLayout sizeForItemAtIndexPath:path].width;
    item[CYLMenuKeys.dataSourceCellTextKey] = @"一个长得多的标签标题";
    [menu setValue:@[[section copy]] forKey:@"dataSource"];
    CGFloat longWidth = [delegate collectionView:collectionView layout:collectionView.collectionViewLayout sizeForItemAtIndexPath:path].width;

    XCTAssertGreaterThan(longWidth, shortWidth + 40, @"The new data kept the old tag's measured width");
}

/// PR #74 review, item 1: the scroll observer of CYLDeallocBlockExecutor is made at the first subscription, and one made in
/// the middle of a scroll does not report that scroll's end. So the menu and the tag list subscribe when they make their
/// scroll view, before any animated tag exists: the observer is one more target of the pan gesture than a plain scroll
/// view has. (The count is read with a private key, in this test only; a real drag cannot be made in a unit test.)
- (void)testTheListsListenToTheirScrollViewBeforeAnyAnimatedTagExists {
    NSUInteger plain = [[[[UIScrollView alloc] init].panGestureRecognizer valueForKey:@"targets"] count];
    NSUInteger plainCollection = [[[[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:[[UICollectionViewFlowLayout alloc] init]].panGestureRecognizer valueForKey:@"targets"] count];

    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = @[@[@"标签 0", @"标签 1"]];
    CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
    menu.menuDataSource = source;
    UIWindow *window = nil;
    UITraitCollection *standard = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge];
    [self cyl_hostChild:menu width:390 traits:standard window:&window];
    UICollectionView *menuCollectionView = [menu valueForKey:@"collectionView"];
    UIScrollView *menuScrollView = (UIScrollView *)menuCollectionView.superview;
    XCTAssertTrue([menuScrollView isKindOfClass:UIScrollView.class]);
    XCTAssertEqual([[menuScrollView.panGestureRecognizer valueForKey:@"targets"] count], plain + 1,
                   @"The menu does not listen to its scroll view before a tag does");

    CYLTagListView *list = [[CYLTagListView alloc] initWithFrame:CGRectMake(0, 0, 390, 300)];
    UICollectionView *listCollectionView = [list valueForKey:@"collectionView"];
    XCTAssertEqual([[listCollectionView.panGestureRecognizer valueForKey:@"targets"] count], plainCollection + 1,
                   @"The tag list does not listen to its scroll view before a tag does");
}

// PR #74 review, third round: the collection view is a window over its content. When something scrolls the
// collection view itself (scrollToItem here; VoiceOver and keyboard focus do the same), the menu must scroll instead,
// so the tag is drawn where the user sees it.
- (void)testScrollingTheCollectionViewItselfScrollsTheMenu {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    NSMutableArray *sections = [NSMutableArray array];
    for (NSInteger section = 0; section < 8; section++) {
        NSMutableArray *titles = [NSMutableArray array];
        for (NSInteger item = 0; item < 120; item++) [titles addObject:[NSString stringWithFormat:@"标签 %ld-%ld", (long)section, (long)item]];
        [sections addObject:titles];
    }
    source.sections = sections;
    CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
    menu.menuDataSource = source;
    menu.defaultVisibleRows = 1000;
    UIWindow *window = nil;
    UITraitCollection *standard = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge];
    [self cyl_hostChild:menu width:390 traits:standard window:&window];
    [menu reloadMenuData];
    [menu.view layoutIfNeeded];
    UICollectionView *collectionView = [menu valueForKey:@"collectionView"];
    UIScrollView *scrollView = (UIScrollView *)collectionView.superview;
    XCTAssertTrue([scrollView isKindOfClass:UIScrollView.class]);
    [scrollView layoutIfNeeded];
    XCTAssertGreaterThan(scrollView.contentSize.height, scrollView.bounds.size.height * 4, @"The menu is not several screens long");
    XCTAssertLessThan(collectionView.bounds.size.height, collectionView.contentSize.height / 2, @"The menu is not windowed");
    CGFloat before = scrollView.contentOffset.y;

    NSIndexPath *far = [NSIndexPath indexPathForItem:60 inSection:6];
    [collectionView scrollToItemAtIndexPath:far atScrollPosition:UICollectionViewScrollPositionCenteredVertically animated:NO];
    [scrollView layoutIfNeeded];
    [collectionView layoutIfNeeded];

    XCTAssertGreaterThan(scrollView.contentOffset.y, before + 1000, @"The menu did not follow the collection view");
    UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:far];
    XCTAssertNotNil(cell, @"The tag has no cell after the scroll");
    CGRect shown = [cell convertRect:cell.bounds toView:scrollView];
    XCTAssertTrue(CGRectContainsRect(scrollView.bounds, shown), @"The tag is not on screen: %@ in %@",
                  NSStringFromCGRect(shown), NSStringFromCGRect(scrollView.bounds));
    window.hidden = YES;
}

// PR #74 review, third round: only the tags near the screen have a cell, so an assistive technology that moves from tag
// to tag (VoiceOver's swipe, Switch Control) would stop at the window's last tag. The menu listens to the system's
// focus notification and scrolls with the focus. The test moves the focus the way such a technology reports it: to
// the last cell that exists, again and again. The focus must reach a tag far below the first window, and every focused
// tag must be on screen. The focus then walks back up to the first tag. A focus on a tag that is fully on screen must
// not move the menu (a finger exploring the screen would lose its place). The focused element is the one VoiceOver
// takes: the first accessibility element of the cell.
- (void)testAnAccessibilityFocusThatMovesFromTagToTagScrollsTheMenu {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    NSMutableArray *sections = [NSMutableArray array];
    for (NSInteger section = 0; section < 8; section++) {
        NSMutableArray *titles = [NSMutableArray array];
        for (NSInteger item = 0; item < 120; item++) [titles addObject:[NSString stringWithFormat:@"标签 %ld-%ld", (long)section, (long)item]];
        [sections addObject:titles];
    }
    source.sections = sections;
    CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
    menu.menuDataSource = source;
    menu.defaultVisibleRows = 1000;
    UIWindow *window = nil;
    UITraitCollection *standard = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge];
    [self cyl_hostChild:menu width:390 traits:standard window:&window];
    [menu reloadMenuData];
    [menu.view layoutIfNeeded];
    UICollectionView *collectionView = [menu valueForKey:@"collectionView"];
    UIScrollView *scrollView = (UIScrollView *)collectionView.superview;
    [scrollView layoutIfNeeded];
    XCTAssertLessThan(collectionView.bounds.size.height, collectionView.contentSize.height / 2, @"The menu is not windowed");
    CGFloat before = scrollView.contentOffset.y;

    NSIndexPath * (^lastPath)(void) = ^NSIndexPath * {
        NSIndexPath *last = nil;
        for (NSIndexPath *path in collectionView.indexPathsForVisibleItems) {
            if (last == nil || [path compare:last] == NSOrderedDescending) last = path;
        }
        return last;
    };
    NSIndexPath * (^firstPath)(void) = ^NSIndexPath * {
        NSIndexPath *first = nil;
        for (NSIndexPath *path in collectionView.indexPathsForVisibleItems) {
            if (first == nil || [path compare:first] == NSOrderedAscending) first = path;
        }
        return first;
    };
    __block __weak id (^elementIn)(UIView *) = nil;
    id (^findElement)(UIView *) = ^id(UIView *view) {
        if (view.isAccessibilityElement) return view;
        for (UIView *subview in view.subviews) {
            id found = elementIn(subview);
            if (found) return found;
        }
        return nil;
    };
    elementIn = findElement;
    void (^focus)(UICollectionViewCell *) = ^(UICollectionViewCell *cell) {
        id element = findElement(cell) ?: cell;
        [NSNotificationCenter.defaultCenter postNotificationName:UIAccessibilityElementFocusedNotification object:nil
                                                        userInfo:@{UIAccessibilityFocusedElementKey: element}];
        [scrollView layoutIfNeeded];
        [collectionView layoutIfNeeded];
    };

    // A tag that is fully on screen: nothing moves.
    UICollectionViewCell *onScreen = nil;
    for (UICollectionViewCell *cell in collectionView.visibleCells) {
        if (CGRectContainsRect(scrollView.bounds, [cell convertRect:cell.bounds toView:scrollView])) { onScreen = cell; break; }
    }
    XCTAssertNotNil(onScreen);
    focus(onScreen);
    XCTAssertEqualWithAccuracy(scrollView.contentOffset.y, before, 0.5, @"A focus on a tag that is on screen moved the menu");

    NSIndexPath *firstWindowEnd = lastPath();
    XCTAssertNotNil(firstWindowEnd);
    XCTAssertLessThan(firstWindowEnd.section, 3, @"The first window already reaches section %ld", (long)firstWindowEnd.section);

    NSIndexPath *focused = nil;
    for (NSInteger step = 0; step < 200; step++) {
        focused = lastPath();
        UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:focused];
        XCTAssertNotNil(cell);
        focus(cell);
        cell = [collectionView cellForItemAtIndexPath:focused];
        XCTAssertNotNil(cell, @"The focused tag lost its cell at step %ld", (long)step);
        CGRect shown = [cell convertRect:cell.bounds toView:scrollView];
        if (!CGRectContainsRect(scrollView.bounds, shown)) {
            XCTFail(@"Step %ld: the focused tag is not on screen: %@ in %@", (long)step, NSStringFromCGRect(shown),
                    NSStringFromCGRect(scrollView.bounds));
            break;
        }
        if (focused.section >= 6) break;
    }
    XCTAssertGreaterThanOrEqual(focused.section, 6, @"The focus stopped at section %ld item %ld (the first window ended at %ld-%ld)",
                                (long)focused.section, (long)focused.item, (long)firstWindowEnd.section, (long)firstWindowEnd.item);
    XCTAssertGreaterThan(scrollView.contentOffset.y, before + 1000, @"The menu did not follow the focus");

    // Back up, tag by tag, to the first tag.
    for (NSInteger step = 0; step < 400; step++) {
        focused = firstPath();
        UICollectionViewCell *cell = [collectionView cellForItemAtIndexPath:focused];
        XCTAssertNotNil(cell);
        focus(cell);
        cell = [collectionView cellForItemAtIndexPath:focused];
        CGRect shown = [cell convertRect:cell.bounds toView:scrollView];
        if (!CGRectContainsRect(scrollView.bounds, shown)) {
            XCTFail(@"Going up, step %ld: the focused tag is not on screen: %@ in %@", (long)step, NSStringFromCGRect(shown),
                    NSStringFromCGRect(scrollView.bounds));
            break;
        }
        if (focused.section == 0 && focused.item == 0) break;
    }
    XCTAssertEqual(focused.section, 0, @"Going up, the focus stopped at section %ld item %ld", (long)focused.section, (long)focused.item);
    XCTAssertEqual(focused.item, 0);
    window.hidden = YES;
}

// testLargeTagSetDoesNotRecursivelyRecomputePreviousItems moved to CYLLeftAlignedLayoutSwiftTests.swift: Objective-C
// cannot subclass the Swift CYLCollectionViewLeftAlignedLayout to count its lookups.

- (void)testUnmeasuredMenuWidthNeverProducesNegativeItemSize {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = @[@[@"测试长文字😀"]];
    UIViewController *menu = [[NSClassFromString(@"CYLClassifyMenuViewController") alloc] init];
    [menu setValue:source forKey:@"menuDataSource"];
    [menu loadViewIfNeeded];
    UICollectionView *collectionView = [menu valueForKey:@"collectionView"];
    collectionView.frame = CGRectMake(0, 0, 0, 240);
    id<UICollectionViewDelegateFlowLayout> delegate = (id<UICollectionViewDelegateFlowLayout>)collectionView.delegate;
    CGSize size = [delegate collectionView:collectionView layout:collectionView.collectionViewLayout sizeForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
    XCTAssertGreaterThanOrEqual(size.width, 0);
}

- (void)testExternalSourceSelectionAndResources {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = @[@[@"All", @"Long external item 😀"], @[@"All", @"Other 🍜"]];
    CYLMultipleFilterController *controller = [[CYLMultipleFilterController alloc] init];
    controller.menuDataSource = source;
    controller.menuDelegate = source;
    [controller loadViewIfNeeded];
    UICollectionView *collection = controller.collectionView;
    NSIndexPath *item = [NSIndexPath indexPathForItem:1 inSection:0];
    [collection.delegate collectionView:collection didSelectItemAtIndexPath:item];
    XCTAssertEqualObjects(source.lastSelection, item);
    XCTAssertTrue([controller.selectedIndexPaths containsObject:item]);
    XCTAssertFalse([controller.selectedIndexPaths containsObject:[NSIndexPath indexPathForItem:0 inSection:0]]);
    [controller confirmButtonClicked:nil];
    XCTAssertEqualObjects(source.confirmed, controller.selectedIndexPaths);
    [controller setSelectedIndexPaths:@[[NSIndexPath indexPathForItem:1 inSection:1]]];
    XCTAssertEqualObjects(controller.selectedIndexPaths, (@[[NSIndexPath indexPathForItem:1 inSection:1]]));
    XCTAssertThrowsSpecificNamed(([controller setSelectedIndexPaths:@[[NSIndexPath indexPathForItem:0 inSection:0],
                                                                      [NSIndexPath indexPathForItem:1 inSection:0]]]),
                                 NSException, NSInvalidArgumentException);
    XCTAssertNotNil([CYLMenuResources imageNamed:@"home_btn_more_normal"]);
    source.sections = @[@[@"New source 🌟"]];
    [controller reloadMenuData];
    XCTAssertEqual([collection numberOfSections], 1);
    XCTAssertEqual([collection numberOfItemsInSection:0], 1);
}

- (void)testCoreLookupsReadTheCoreBundle {
    NSString *saved = CYLMenuResources.preferredLanguage;
    CYLMenuResources.preferredLanguage = @"en";
    // Two lookups, two bundles: the core's and the demo app's.
    XCTAssertEqualObjects([CYLMenuResources localizedStringForKey:@"CYLMenuNewTag"], @"New Tag");
    XCTAssertEqualObjects([CYLMenuResources localizedStringForKey:@"CYLMenuNewTag" language:@"en"], @"New Tag");
    XCTAssertEqualObjects([CYLMenuResources localizedStringForKey:@"重置筛选条件"], @"重置筛选条件", @"Demo strings are not in the core bundle");
    XCTAssertNotNil([CYLMenuResources imageNamed:@"cyl_tag_plus"]);
    // The demo app's lookup over its own bundle: testDemoLookupReadsItsOwnBundle (CYLClassifyMenuDemoTests.swift).
    CYLMenuResources.preferredLanguage = saved;
}

/*
 * Every image the core loads comes from the folder bundle CYLClassifyMenuImages.bundle, which CocoaPods and Swift
 * Package Manager both ship; the three that were template images in the old asset catalog are still templates.
 */
- (void)testEveryCoreImageLoads {
    NSArray<NSString *> *names = @[@"cyl_trash", @"home_btn_more_normal", @"home_btn_more_selected", @"cyl_fold_chevron",
                                   @"cyl_more", @"cyl_tag_plus", @"home_btn_shrink", @"tag_btn_background_highlighted",
                                   @"btn_slide_normal", @"btn_slide_selected"];
    NSArray<NSString *> *templates = @[@"cyl_fold_chevron", @"cyl_more", @"cyl_tag_plus"];
    for (NSString *name in names) {
        UIImage *image = [CYLMenuResources imageNamed:name];
        XCTAssertNotNil(image, @"%@", name);
        XCTAssertGreaterThan(image.size.width, 0, @"%@", name);
        if ([templates containsObject:name]) {
            XCTAssertEqual(image.renderingMode, UIImageRenderingModeAlwaysTemplate, @"%@", name);
            XCTAssertTrue(image == [CYLMenuResources imageNamed:name], @"%@ is one instance", name);
        }
    }
}

- (void)testTagListViewsHaveStableAccessibilityIdentifiers {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = @[@[@"All", @"One", @"Two", @"Three", @"Four", @"Five", @"Six", @"Seven", @"Eight", @"Nine"]];
    CYLMenuFoldControl *fold = [[CYLMenuFoldControl alloc] initWithPosition:CYLMenuFoldControlPositionFooter
                                                                    content:CYLMenuFoldControlContentIcon];
    CYLTagListView *list = [[CYLTagListView alloc] initWithFoldControl:fold];
    list.frame = CGRectMake(0, 0, 200, 400);
    list.title = @"Tags";
    list.defaultVisibleRows = 1;
    list.menuDataSource = source;
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 200, 400)];
    [window addSubview:list];
    [list reloadMenuData];
    [list layoutIfNeeded];
    XCTAssertEqualObjects(list.titleView.accessibilityIdentifier, @"CYLTagListTitle");
    XCTAssertTrue(list.titleView.isAccessibilityElement);
    XCTAssertTrue(list.titleView.accessibilityTraits & UIAccessibilityTraitHeader);
    NSMutableArray<UIView *> *stack = [NSMutableArray arrayWithObject:list];
    NSMutableArray<UIView *> *items = [NSMutableArray array];
    UIView *foldControl = nil;
    while (stack.count > 0) {
        UIView *view = stack.lastObject;
        [stack removeLastObject];
        // The identifiers of CYLTagListAccessibilityIdentifier (Swift only), which never change.
        if ([view.accessibilityIdentifier isEqualToString:@"CYLTagListItem"]) {
            [items addObject:view];
        } else if ([view.accessibilityIdentifier isEqualToString:@"CYLTagListFoldControl"] && !view.hidden) {
            foldControl = view;
        }
        [stack addObjectsFromArray:view.subviews];
    }
    XCTAssertTrue(items.count > 0);
    XCTAssertTrue([[items valueForKey:@"accessibilityLabel"] containsObject:@"One"], @"Tags are found by their label");
    XCTAssertNotNil(foldControl, @"The fold control is found by its identifier");
    XCTAssertTrue(foldControl.accessibilityLabel.length > 0);
    XCTAssertTrue(foldControl.accessibilityTraits & UIAccessibilityTraitButton);
}

- (void)testSectionHeaderFitsItsActualWidth {
    CYLFilterHeaderView *header = [[CYLFilterHeaderView alloc] initWithFrame:CGRectMake(0, 0, 320, 38)];
    for (NSNumber *width in @[@320, @240, @390]) {
        header.frame = CGRectMake(0, 0, width.doubleValue, 38);
        [header setNeedsLayout];
        [header layoutIfNeeded];
        XCTAssertLessThanOrEqual(CGRectGetMaxX(header.moreButton.frame), width.doubleValue);
        XCTAssertLessThanOrEqual(CGRectGetMaxX(header.titleButton.frame), CGRectGetMinX(header.moreButton.frame));
    }
}

/*!
 * The classify menu's tags, its header title and its "more" button are CYLTagButtons, so they place an icon and a
 * title (and an animated icon) the way every tag does: the style's spacing, the same frames on every layout pass.
 */
- (void)testClassifyMenuButtonsAreTagButtons {
    CYLCollectionViewCell *cell = [[CYLCollectionViewCell alloc] initWithFrame:CGRectMake(0, 0, 120, 30)];
    CYLIndexPathButton *button = cell.button;
    XCTAssertTrue([button isKindOfClass:[CYLTagButton class]]);
    button.frame = CGRectMake(0, 0, 120, 30);
    button.image = [CYLMenuResources imageNamed:@"home_btn_shrink"];
    button.title = @"Item 🌟";
    [button layoutIfNeeded];
    XCTAssertEqualObjects(button.accessibilityLabel, @"Item 🌟");
    XCTAssertEqualWithAccuracy(CGRectGetMinX(button.titleLabel.frame) - CGRectGetMaxX(button.imageView.frame), 5, 0.5,
                               @"CYLMenuStyle.classifyMenuTag()'s spacing");
    XCTAssertLessThanOrEqual(CGRectGetMaxX(button.titleLabel.frame), CGRectGetWidth(button.bounds));
    CGRect firstImage = button.imageView.frame;
    CGRect firstTitle = button.titleLabel.frame;
    for (NSInteger pass = 0; pass < 3; pass++) {
        [button setNeedsLayout];
        [button layoutIfNeeded];
    }
    XCTAssertTrue(CGRectEqualToRect(button.imageView.frame, firstImage), @"%@ vs %@", NSStringFromCGRect(button.imageView.frame), NSStringFromCGRect(firstImage));
    XCTAssertTrue(CGRectEqualToRect(button.titleLabel.frame, firstTitle));

    CYLFilterHeaderView *header = [[CYLFilterHeaderView alloc] initWithFrame:CGRectMake(0, 0, 320, 38)];
    XCTAssertTrue([header.moreButton isKindOfClass:[CYLTagButton class]]);
    header.moreButton.hidden = NO;
    header.titleButton.title = @"Section";
    [header layoutIfNeeded];
    [header.titleButton layoutIfNeeded];
    [header.moreButton layoutIfNeeded];
    CGRect moreTitle = header.moreButton.titleLabel.frame;
    CGRect moreImage = header.moreButton.imageView.frame;
    XCTAssertGreaterThan(CGRectGetWidth(moreTitle), 0);
    XCTAssertLessThanOrEqual(CGRectGetMaxX(moreTitle), CGRectGetMinX(moreImage), @"The arrow after the title");
    XCTAssertLessThanOrEqual(CGRectGetMaxX(moreImage), CGRectGetWidth(header.moreButton.bounds) + 0.5);
    XCTAssertEqualWithAccuracy(CGRectGetMinX(header.titleButton.titleLabel.frame), 16, 0.5, @"The title's leading inset");
    NSString *expand = header.moreButton.title;
    header.moreButton.selected = YES;
    XCTAssertEqualObjects(header.moreButton.title, header.moreButton.collapseTitle);
    XCTAssertNotEqualObjects(header.moreButton.title, expand);
}

- (UIViewController *)cyl_hostChild:(UIViewController *)child
                              width:(CGFloat)width
                             traits:(UITraitCollection *)traits
                             window:(UIWindow **)outWindow {
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, width, 600)];
    UIViewController *parent = [[UIViewController alloc] init];
    window.rootViewController = parent;
    [window makeKeyAndVisible];
    [parent addChildViewController:child];
    child.view.frame = parent.view.bounds;
    child.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [parent.view addSubview:child.view];
    [child didMoveToParentViewController:parent];
    [parent setOverrideTraitCollection:traits forChildViewController:child];
    [child.view setNeedsLayout];
    [child.view layoutIfNeeded];
    *outWindow = window;
    return parent;
}

- (void)testAccessibilityTextSizesScaleTagsWithoutOverlapOrOverflow {
    UIContentSizeCategory category = UIContentSizeCategoryAccessibilityExtraExtraExtraLarge;
    UITraitCollection *large = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:category];
    UITraitCollection *standard = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge];
    UIFont *standardFont = [CYLTagMetrics titleFontForTraitCollection:standard];
    UIFont *largeFont = [CYLTagMetrics titleFontForTraitCollection:large];
    XCTAssertEqualWithAccuracy(standardFont.pointSize, CYLTagMetrics.titleFontSize, 0.01);
    XCTAssertGreaterThan(largeFont.pointSize, standardFont.pointSize);
    XCTAssertLessThanOrEqual(largeFont.pointSize, CYLTagMetrics.titleFontSize * CYLTagMetrics.maximumFontScale + 0.01);
    XCTAssertGreaterThan([CYLTagMetrics tagHeightForFont:largeFont minimumHeight:30], 30);

    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = [self longEmojiSections];
    CYLLayoutFixture *fixture = [[CYLLayoutFixture alloc] init];
    fixture.sections = source.sections;
    for (NSNumber *width in @[@320, @240]) {
        CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
        menu.menuDataSource = source;
        menu.defaultVisibleRows = 1000;  // Show every row so all items are laid out.
        UIWindow *window = nil;
        [self cyl_hostChild:menu width:width.doubleValue traits:large window:&window];
        UICollectionView *collection = [menu valueForKey:@"collectionView"];
        XCTAssertEqualObjects(collection.traitCollection.preferredContentSizeCategory, category);
        [collection layoutIfNeeded];
        [self assertNoOverlaps:collection fixture:fixture];
        UICollectionViewLayoutAttributes *first =
            [collection.collectionViewLayout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
        XCTAssertEqualWithAccuracy(CGRectGetHeight(first.frame), [CYLTagMetrics tagHeightForFont:largeFont minimumHeight:30], 0.5);
        // Give the collection a fixed viewport, as the other controller tests do,
        // so scrolling exercises cell reuse.
        collection.frame = CGRectMake(0, 0, width.doubleValue, 240);
        [collection layoutIfNeeded];
        [self scrollAndCheck:collection fixture:fixture buttonKey:@"button"];
        XCTAssertGreaterThan(collection.visibleCells.count, 0u);
        for (UICollectionViewCell *cell in collection.visibleCells) {
            CYLTagButton *button = [cell valueForKey:@"button"];
            XCTAssertEqualWithAccuracy(button.titleLabel.font.pointSize, largeFont.pointSize, 0.01);
        }
        for (UICollectionReusableView *view in [collection visibleSupplementaryViewsOfKind:UICollectionElementKindSectionHeader]) {
            CYLFilterHeaderView *header = (CYLFilterHeaderView *)view;
            XCTAssertLessThanOrEqual(CGRectGetMaxX(header.moreButton.frame), CGRectGetWidth(header.bounds) + 0.5);
        }
        window.hidden = YES;
    }

    NSMutableArray *filterTitles = [NSMutableArray array];
    for (NSArray *section in @[@[@"全部", @"北京"], [@[@"全部"] arrayByAddingObjectsFromArray:CYLTestAllTags()]]) {
        NSMutableArray *titles = [NSMutableArray array];
        for (NSString *title in section) {
            [titles addObject:[title stringByAppendingString:@" 🧑‍💻🍜 长筛选文字"]];
        }
        [filterTitles addObject:titles];
    }
    CYLTestMenuSource *filterSource = [[CYLTestMenuSource alloc] init];
    filterSource.sections = filterTitles;
    fixture.sections = filterTitles;
    for (NSNumber *width in @[@320, @240]) {
        CYLMultipleFilterController *filter = [[CYLMultipleFilterController alloc] init];
        filter.menuDataSource = filterSource;
        UIWindow *window = nil;
        [self cyl_hostChild:filter width:width.doubleValue traits:large window:&window];
        UICollectionView *collection = filter.collectionView;
        CGFloat panelWidth = CGRectGetWidth(collection.bounds);
        XCTAssertLessThan(panelWidth, width.doubleValue);
        XCTAssertEqualWithAccuracy(CGRectGetMinX(filter.restoreButton.frame), 0, 0.5);
        XCTAssertEqualWithAccuracy(CGRectGetMaxX(filter.okButton.frame), panelWidth, 0.5);
        XCTAssertEqualWithAccuracy(CGRectGetMaxX(filter.restoreButton.frame), CGRectGetMinX(filter.okButton.frame), 0.5);
        XCTAssertEqualWithAccuracy(CGRectGetMaxY(filter.okButton.frame), CGRectGetHeight(filter.view.bounds), 0.5);
        [collection reloadData];
        [collection layoutIfNeeded];
        [self assertNoOverlaps:collection fixture:fixture];
        UICollectionViewLayoutAttributes *first =
            [collection.collectionViewLayout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]];
        XCTAssertEqualWithAccuracy(CGRectGetHeight(first.frame), [CYLTagMetrics tagHeightForFont:largeFont minimumHeight:30], 0.5);
        collection.frame = CGRectMake(0, 0, panelWidth, 240);
        [collection layoutIfNeeded];
        [self scrollAndCheck:collection fixture:fixture buttonKey:@"titleButton"];
        for (UICollectionViewCell *cell in collection.visibleCells) {
            // VoiceOver: the filter cell is the element, labelled with its title.
            CYLTagButton *button = [cell valueForKey:@"titleButton"];
            XCTAssertTrue(cell.isAccessibilityElement);
            XCTAssertEqualObjects(cell.accessibilityLabel, button.title);
            XCTAssertEqual((BOOL)(cell.accessibilityTraits & UIAccessibilityTraitSelected), button.selected);
        }
        [collection setContentOffset:CGPointMake(0, -collection.contentInset.top) animated:NO];
        [collection layoutIfNeeded];
        NSArray *headers = [collection visibleSupplementaryViewsOfKind:UICollectionElementKindSectionHeader];
        XCTAssertGreaterThan(headers.count, 0u);
        for (CYLMultipleFilterHeaderView *header in headers) {
            [header layoutIfNeeded];
            XCTAssertLessThanOrEqual(CGRectGetMaxX(header.titleButton.frame), CGRectGetWidth(header.bounds) + 0.5);
            XCTAssertGreaterThan(header.titleButton.title.length, 0u);
        }
        window.hidden = YES;
    }
}

- (void)testMenuRemeasuresWhenTextSizeChanges {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = [self longEmojiSections];
    CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
    menu.menuDataSource = source;
    UITraitCollection *standard = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge];
    UIWindow *window = nil;
    UIViewController *parent = [self cyl_hostChild:menu width:320 traits:standard window:&window];
    UICollectionView *collection = [menu valueForKey:@"collectionView"];
    NSInteger standardCount = [collection numberOfItemsInSection:0];
    CGFloat standardHeight = CGRectGetHeight([collection.collectionViewLayout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame);

    UITraitCollection *large = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryAccessibilityExtraExtraExtraLarge];
    [parent setOverrideTraitCollection:large forChildViewController:menu];
    [menu.view setNeedsLayout];
    [menu.view layoutIfNeeded];
    [collection layoutIfNeeded];
    CGFloat largeHeight = CGRectGetHeight([collection.collectionViewLayout layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]].frame);
    XCTAssertGreaterThan(largeHeight, standardHeight);
    // Larger text fits fewer tags on the first row, so the collapsed count is re-measured.
    XCTAssertLessThanOrEqual([collection numberOfItemsInSection:0], standardCount);
    window.hidden = YES;
}


/*!
 * Objective-C callers (a React Native wrapper, for example) see the tag list's API, not only its Swift callers:
 * the configuration, the playback options, measuring, folding, selection and the tags API.
 */
- (void)testTagListViewAPIIsVisibleToObjectiveC {
    NSDictionary *configuration = @{
        @"selectionMode": @"multiple",
        @"sections": @[@{@"title": @"Cities", @"items": @[@"Beijing", @"Shanghai", @"Hangzhou"]}],
    };
    CYLTagListView *list = [[CYLTagListView alloc] initWithConfiguration:configuration];
    XCTAssertNotNil(list.configurationDataSource);
    XCTAssertEqual(list.selectionMode, CYLMenuSelectionModeMultiple);
    list.frame = CGRectMake(0, 0, 320, 200);
    UIWindow *window = [[UIWindow alloc] initWithFrame:list.frame];
    [window addSubview:list];
    [list layoutIfNeeded];
    XCTAssertGreaterThan([list heightThatFitsWidth:320], 0);
    XCTAssertGreaterThanOrEqual(list.contentHeight, 0);
    NSInteger visible = [list numberOfVisibleItemsInSection:0];
    XCTAssertTrue(visible > 0 && visible <= 3, @"%ld", (long)visible);
    XCTAssertFalse([list isSectionExpanded:0]);
    [list setExpanded:YES forSection:0 animated:NO];
    XCTAssertTrue([list isSectionExpanded:0]);

    list.animationSpeed = @2;
    XCTAssertEqualObjects(list.animationSpeed, @2, @"An NSNumber in Objective-C");
    list.animationSpeed = nil;
    XCTAssertNil(list.animationSpeed, @"nil: each tag's style.animationSpeed");
    list.animationLoops = YES;
    [list playAllAnimations];

    [list deselectAllItems];
    [list selectItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]];
    [list selectItemAtIndexPath:[NSIndexPath indexPathForItem:2 inSection:0]];
    XCTAssertEqualObjects(list.selectedTitles, (@[@"Shanghai", @"Hangzhou"]));
    [list deselectAllItems];
    XCTAssertEqual(list.selectedIndexPaths.count, 0u);
    [list applyConfiguration:@{@"selectionMode": @"single"}];
    XCTAssertEqual(list.selectionMode, CYLMenuSelectionModeSingle);
    XCTAssertNotNil([list tagButtonAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]]);

    CYLTagListView *tags = [[CYLTagListView alloc] initWithFrame:CGRectMake(0, 0, 320, 200)];
    [tags addTagsWithTitles:@[@"Swift", @"Kotlin"]];
    [tags addTagWithTitle:@"ArkTS"];
    [tags insertTagWithTitle:@"Objective-C" atIndex:0];
    __block NSString *tappedTitle = nil;
    tags.tagClickHandler = ^(NSInteger index, NSString *title) {
        tappedTitle = title;
    };
    XCTAssertNotNil(tags.tagClickHandler, @"Objective-C's route of tagClickHandler: index and title");
    tags.tagClickHandler(1, @"Swift");
    XCTAssertEqualObjects(tappedTitle, @"Swift");
    XCTAssertEqual([tags.menuDataSource menuNumberOfItemsInSection:0], 4);
    XCTAssertEqualObjects([tags.menuDataSource menuTitleForItemAtIndexPath:[NSIndexPath indexPathForItem:0 inSection:0]],
                          @"Objective-C");
    [tags removeTagAtIndex:0];
    XCTAssertEqual([tags.menuDataSource menuNumberOfItemsInSection:0], 3);
    [tags removeAllTags];
    XCTAssertEqual([tags.menuDataSource menuNumberOfItemsInSection:0], 0);

    [tags setTagsWithTitles:@[@"One", @"Two"]];
    XCTAssertEqual([tags.menuDataSource menuNumberOfItemsInSection:0], 2);
    tags.selectionMode = CYLMenuSelectionModeMultiple;
    [tags toggleSelectionOfItemAtIndexPath:[NSIndexPath indexPathForItem:1 inSection:0]];
    XCTAssertEqualObjects(tags.selectedTitles, @[@"Two"]);

    // The Objective-C core's factories and initializer, kept for its Objective-C callers.
    XCTAssertNotNil([CYLTagListView tagListViewWithConfiguration:configuration].configurationDataSource);
    XCTAssertNotNil([CYLTagListView tagListViewWithFoldPosition:CYLMenuFoldControlPositionFooter
                                                        content:CYLMenuFoldControlContentIcon].foldControl);
    CYLTagListView *titled = [[CYLTagListView alloc] initWithFoldControl:nil title:@"Tags"
                                                           titlePosition:CYLMenuTitlePositionTopLeading];
    XCTAssertEqualObjects(titled.title, @"Tags");
    NSError *factoryError = nil;
    XCTAssertNil([CYLTagListView tagListViewWithConfigurationFile:@"/no/such/tags.json" error:&factoryError]);
    XCTAssertNotNil(factoryError);

    NSError *error = nil;
    XCTAssertNil([CYLTagListView configurationWithContentsOfFile:@"/no/such/tags.json" error:&error]);
    XCTAssertEqualObjects(error.domain, @"CYLMenuConfigurationErrorDomain");
    window.hidden = YES;
}

/*!
 * CYLTagButton on its own (a search bar item, a placeholder's icon) from Objective-C: the convenience initializers,
 * the badge, the icon above the title and the measurement, as the React Native wrappers (Objective-C++) call them.
 */
- (void)testTagButtonStandaloneAPIIsVisibleToObjectiveC {
    UIImage *image = [UIImage systemImageNamed:@"house"];
    CYLTagButton *button = [[CYLTagButton alloc] initWithTitle:@"Home" image:image];
    XCTAssertEqualObjects(button.title, @"Home");
    XCTAssertTrue(button.isAccessibilityElement);
    XCTAssertTrue(CGSizeEqualToSize(button.bounds.size, button.intrinsicContentSize));
    // The badge is CYLAnimatedItemView's (CYLBadge on badgeAnchorView), which the tag keeps on its icon.
    XCTAssertNil(button.badgeValue);
    XCTAssertFalse(button.isShowingBadge);
    button.badgeValue = @"3";
    [button layoutIfNeeded];
    // CYLBadge shows the badge on a later run loop turn while its host is not laid out yet (cyl_isReady), so wait for it.
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (!button.isShowingBadge && deadline.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
    XCTAssertTrue(button.isShowingBadge);
    // The value is the badge description CYLUtils localizes ("3 new messages" in English), not the bare number.
    XCTAssertTrue([button.accessibilityValue containsString:@"3"], @"%@", button.accessibilityValue);

    NSURL *url = [NSURL fileURLWithPath:@"/no/such/file.json"];
    CYLTagButton *animated = [[CYLTagButton alloc] initWithTitle:nil image:image animationURL:url];
    XCTAssertEqualObjects(animated.animationURL, url);
    // CYLAnimatedItemView's members, inherited and redeclared by CYLTagButton, so only CollectionViewClassifyMenu is imported; no engine in this project's Podfile, so the
    // static image shows and the playback methods do nothing.
    XCTAssertNil(animated.animationView);
    XCTAssertEqual(animated.imageView.image, image, @"The static image, not the placeholder");
    [animated playAnimation];
    [animated restartAnimation];
    [animated stopAnimation];
    XCTAssertEqual(animated.accessoryView, animated.deleteIndicatorLabel, @"The delete indicator is the accessory");

    XCTAssertEqual(CYLTagImagePlacementTop, 2);
    XCTAssertEqual(CYLTagImagePlacementBottom, 3);
    CGFloat height = [CYLTagButton heightForTitle:@"Home" iconSize:CGSizeMake(24, 40)
                                            style:button.style traitCollection:nil];
    XCTAssertGreaterThan(height, 40, @"The taller icon and the insets");
}


#pragma mark Issue #1: selection after scrolling; issue #13: every device width and text size

/*!
 * Every visible tag shows selected exactly when it is in `expected`, scrolling down and up three times so that cells
 * are reused for other items.
 */
- (void)assertSelection:(NSSet<NSIndexPath *> *)expected
                     in:(UICollectionView *)collection
              buttonKey:(NSString *)buttonKey
                  label:(NSString *)label {
    for (NSInteger pass = 0; pass < 3; pass++) {
        CGFloat maxY = MAX(0, collection.contentSize.height - CGRectGetHeight(collection.bounds));
        NSMutableArray<NSNumber *> *offsets = [NSMutableArray array];
        for (CGFloat y = 0; y < maxY; y += 150) [offsets addObject:@(y)];
        [offsets addObject:@(maxY)];
        for (CGFloat y = maxY; y > 0; y -= 150) [offsets addObject:@(y)];
        [offsets addObject:@0];
        for (NSNumber *offset in offsets) {
            [collection setContentOffset:CGPointMake(0, offset.doubleValue) animated:NO];
            [collection layoutIfNeeded];
            XCTAssertGreaterThan(collection.indexPathsForVisibleItems.count, 0u, @"%@", label);
            for (NSIndexPath *indexPath in collection.indexPathsForVisibleItems) {
                CYLTagButton *button = [[collection cellForItemAtIndexPath:indexPath] valueForKey:buttonKey];
                XCTAssertEqual(button.selected, [expected containsObject:indexPath],
                               @"%@: %@ at offset %@", label, indexPath, offset);
            }
        }
    }
}

- (void)tapItem:(NSIndexPath *)indexPath in:(UICollectionView *)collection {
    [collection scrollToItemAtIndexPath:indexPath atScrollPosition:UICollectionViewScrollPositionCenteredVertically animated:NO];
    [collection layoutIfNeeded];
    XCTAssertNotNil([collection cellForItemAtIndexPath:indexPath]);
    [collection.delegate collectionView:collection didSelectItemAtIndexPath:indexPath];
    [collection layoutIfNeeded];
}

static NSIndexPath *CYLPath(NSInteger item, NSInteger section) {
    return [NSIndexPath indexPathForItem:item inSection:section];
}

/*!
 * Issue #1: after one item of a section was selected, scrolling several times showed the wrong items selected (reused
 * cells kept the state of the item they showed before). Every combination in the filter: the default "All" in every
 * section, one item in every section, several in one section, taps after scrolling (select, deselect, "All", the last
 * item deselected falls back to "All"), nothing; and the classify menu's single selection.
 */
- (void)testIssue1EverySelectionCombinationSurvivesRepeatedScrolling {
    NSMutableArray *titles = [NSMutableArray array];
    for (NSInteger section = 0; section < 6; section++) {
        NSMutableArray *items = [NSMutableArray arrayWithObject:@"全部"];
        for (NSInteger item = 1; item < 14; item++) {
            [items addObject:[NSString stringWithFormat:@"S%ld 标签 %ld%@", (long)section, (long)item,
                              item % 3 ? @"" : @" 🧑‍🍳 长文字"]];
        }
        [titles addObject:items];
    }
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = titles;
    UITraitCollection *standard = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:UIContentSizeCategoryLarge];

    CYLMultipleFilterController *filter = [[CYLMultipleFilterController alloc] init];
    filter.menuDataSource = source;
    UIWindow *window = nil;
    [self cyl_hostChild:filter width:390 traits:standard window:&window];
    UICollectionView *collection = filter.collectionView;
    collection.frame = CGRectMake(0, 0, CGRectGetWidth(collection.bounds), 240);
    [collection layoutIfNeeded];
    XCTAssertGreaterThan(collection.contentSize.height, 3 * CGRectGetHeight(collection.bounds), @"Scrolling reuses cells");

    NSMutableSet *expected = [NSMutableSet set];
    for (NSInteger section = 0; section < 6; section++) [expected addObject:CYLPath(0, section)];
    XCTAssertEqualObjects([NSSet setWithArray:filter.selectedIndexPaths], expected);
    [self assertSelection:expected in:collection buttonKey:@"titleButton" label:@"default: All in every section"];

    [expected removeAllObjects];
    for (NSInteger section = 0; section < 6; section++) [expected addObject:CYLPath(1 + (section * 5) % 13, section)];
    [filter setSelectedIndexPaths:expected.allObjects];
    XCTAssertEqualObjects([NSSet setWithArray:filter.selectedIndexPaths], expected);
    [self assertSelection:expected in:collection buttonKey:@"titleButton" label:@"one item in every section"];

    expected = [NSMutableSet setWithArray:@[CYLPath(1, 2), CYLPath(4, 2), CYLPath(9, 2), CYLPath(13, 2), CYLPath(7, 5)]];
    [filter setSelectedIndexPaths:expected.allObjects];
    [self assertSelection:expected in:collection buttonKey:@"titleButton" label:@"several items in one section"];

    [self tapItem:CYLPath(4, 2) in:collection];  // Deselects.
    [self tapItem:CYLPath(3, 4) in:collection];  // Selects in a section with nothing selected.
    [expected removeObject:CYLPath(4, 2)];
    [expected addObject:CYLPath(3, 4)];
    XCTAssertEqualObjects([NSSet setWithArray:filter.selectedIndexPaths], expected);
    [self assertSelection:expected in:collection buttonKey:@"titleButton" label:@"taps after scrolling"];

    [self tapItem:CYLPath(0, 2) in:collection];  // "All" replaces the section's items.
    [self tapItem:CYLPath(7, 5) in:collection];  // The section's last item: falls back to "All".
    expected = [NSMutableSet setWithArray:@[CYLPath(0, 2), CYLPath(3, 4), CYLPath(0, 5)]];
    XCTAssertEqualObjects([NSSet setWithArray:filter.selectedIndexPaths], expected);
    [self assertSelection:expected in:collection buttonKey:@"titleButton" label:@"All and the fallback to All"];

    [filter setSelectedIndexPaths:@[]];
    XCTAssertEqualObjects(filter.selectedIndexPaths, @[]);
    [self assertSelection:[NSSet set] in:collection buttonKey:@"titleButton" label:@"nothing selected"];
    window.hidden = YES;

    CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
    menu.menuDataSource = source;
    menu.defaultVisibleRows = 1000;
    [self cyl_hostChild:menu width:390 traits:standard window:&window];
    UICollectionView *menuCollection = [menu valueForKey:@"collectionView"];
    menuCollection.frame = CGRectMake(0, 0, 390, 240);
    [menuCollection layoutIfNeeded];
    for (NSIndexPath *selection in @[CYLPath(3, 0), CYLPath(12, 3), CYLPath(1, 5)]) {
        menu.selectedIndexPath = selection;
        [self assertSelection:[NSSet setWithObject:selection] in:menuCollection buttonKey:@"button"
                        label:[NSString stringWithFormat:@"classify menu, %@", selection]];
    }
    menu.selectedIndexPath = nil;
    [self assertSelection:[NSSet set] in:menuCollection buttonKey:@"button" label:@"classify menu, nothing selected"];
    window.hidden = YES;
}

/*!
 * Issue #13: cells overlapped after reuse. The classify menu and the filter with long emoji titles, on the narrowest
 * to the widest screen this project supports (320 pt to a 13-inch iPad in landscape) and at the smallest, the default,
 * the largest standard and the largest accessibility text size: no overlap, every title on its own cell after
 * scrolling through the whole list.
 */
- (void)testIssue13TagsStayApartOnEveryDeviceWidthAndTextSize {
    CYLTestMenuSource *source = [[CYLTestMenuSource alloc] init];
    source.sections = [self longEmojiSections];
    CYLLayoutFixture *fixture = [[CYLLayoutFixture alloc] init];
    fixture.sections = source.sections;
    NSArray<UIContentSizeCategory> *categories = @[UIContentSizeCategoryExtraSmall, UIContentSizeCategoryLarge,
                                                   UIContentSizeCategoryExtraExtraExtraLarge,
                                                   UIContentSizeCategoryAccessibilityExtraExtraExtraLarge];
    // iPhone SE (1st generation) / 3.5-inch width, iPhone SE (3rd generation), iPhone 17 Pro, iPhone 17 Pro Max,
    // iPad mini in portrait, 13-inch iPad Pro in landscape.
    for (NSNumber *width in @[@320, @375, @402, @440, @744, @1366]) {
        for (UIContentSizeCategory category in categories) {
            UITraitCollection *traits = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:category];
            CYLClassifyMenuViewController *menu = [[CYLClassifyMenuViewController alloc] init];
            menu.menuDataSource = source;
            menu.defaultVisibleRows = 1000;
            UIWindow *window = nil;
            [self cyl_hostChild:menu width:width.doubleValue traits:traits window:&window];
            UICollectionView *collection = [menu valueForKey:@"collectionView"];
            XCTAssertEqualObjects(collection.traitCollection.preferredContentSizeCategory, category);
            collection.frame = CGRectMake(0, 0, width.doubleValue, 240);
            [collection layoutIfNeeded];
            [self assertNoOverlaps:collection fixture:fixture];
            [self scrollAndCheck:collection fixture:fixture buttonKey:@"button"];
            window.hidden = YES;
        }
    }
}

@end
