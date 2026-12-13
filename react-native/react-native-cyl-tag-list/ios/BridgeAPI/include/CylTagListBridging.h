#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * The Swift bridge (`CylTagListBridge`, ios/Bridge) as the Fabric component view (ios/Component) uses it. The view reaches the
 * bridge only through this protocol, so it needs no Swift-generated header: under Swift Package Manager the bridge is another
 * module, which an Objective-C++ file cannot import without C++ modules. The bridge declares the conformance, so the compiler
 * checks that both sides match.
 */
@protocol CylTagListBridging <NSObject>

/** A tap on a tag: `section`, `item`, `title`. */
@property (nonatomic, copy, nullable) void (^onTap)(NSDictionary<NSString *, id> *tag);
/** A long press on a tag: `section`, `item`, `title`. */
@property (nonatomic, copy, nullable) void (^onLongPress)(NSDictionary<NSString *, id> *tag);
/** A deletable tag was removed by its delete indicator: `section`, `item` (where it was). */
@property (nonatomic, copy, nullable) void (^onDelete)(NSDictionary<NSString *, id> *position);
/** A section was expanded or collapsed: `section`, `expanded` (an NSNumber BOOL). */
@property (nonatomic, copy, nullable) void (^onExpanded)(NSDictionary<NSString *, id> *change);
/** Every selected tag, in order, after the selection changed. */
@property (nonatomic, copy, nullable) void (^onSelection)(NSArray<NSDictionary<NSString *, id> *> *items);
/** The list's content height for its width, after it changed. */
@property (nonatomic, copy, nullable) void (^onContentHeight)(double height);

/** The configuration dictionary of the native list, as JSON. */
- (void)setConfigurationJSON:(NSString *)json;
/** 0 keeps each animation's own speed. */
- (void)setAnimationSpeed:(double)speed;
/** Repeats the animated icons after they start playing. */
- (void)setAnimationLoops:(BOOL)loops;
/** What a bar the list does not know covers at the screen's bottom. */
- (void)setBottomOverlayInset:(double)inset;
/** "aspectFit", "aspectFill" or "scaleToFill" (any case); anything else, or empty: the native default. */
- (void)setAnimationContentMode:(NSString *)name;
/** Sends the content height again, even when it did not change. */
- (void)resendContentHeight;
/** Plays every animated icon on screen from progress 0. */
- (void)playAll;

@end

NS_ASSUME_NONNULL_END
