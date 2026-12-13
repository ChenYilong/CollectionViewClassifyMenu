#import "CylTagListView.h"

#import <react/renderer/components/CylTagListViewSpec/ComponentDescriptors.h>
#import <react/renderer/components/CylTagListViewSpec/EventEmitters.h>
#import <react/renderer/components/CylTagListViewSpec/Props.h>
#import <react/renderer/components/CylTagListViewSpec/RCTComponentViewHelpers.h>

#import "CylTagListBridging.h"

using namespace facebook::react;

@interface CylTagListView () <RCTCylTagListViewViewProtocol>
@end

@implementation CylTagListView {
  UIView<CylTagListBridging> *_view;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<CylTagListViewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame
{
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const CylTagListViewProps>();
    _props = defaultProps;
    // By name: the bridge is Swift (ios/Bridge); this file knows it only through CylTagListBridging.
    Class bridgeClass = NSClassFromString(@"CylTagListBridge");
    NSAssert(bridgeClass != nil, @"CylTagListBridge (ios/Bridge) is not linked");
    _view = [[bridgeClass alloc] init];
    __weak __typeof(self) weakSelf = self;
    _view.onTap = ^(NSDictionary<NSString *, id> *tag) {
      auto emitter = [weakSelf emitter];
      if (emitter) {
        emitter->onTagTap(CylTagListViewEventEmitter::OnTagTap{
            [tag[@"section"] intValue], [tag[@"item"] intValue], std::string([tag[@"title"] UTF8String])});
      }
    };
    _view.onLongPress = ^(NSDictionary<NSString *, id> *tag) {
      auto emitter = [weakSelf emitter];
      if (emitter) {
        emitter->onTagLongPress(CylTagListViewEventEmitter::OnTagLongPress{
            [tag[@"section"] intValue], [tag[@"item"] intValue], std::string([tag[@"title"] UTF8String])});
      }
    };
    _view.onDelete = ^(NSDictionary<NSString *, id> *position) {
      auto emitter = [weakSelf emitter];
      if (emitter) {
        emitter->onTagDelete(CylTagListViewEventEmitter::OnTagDelete{[position[@"section"] intValue], [position[@"item"] intValue]});
      }
    };
    _view.onExpanded = ^(NSDictionary<NSString *, id> *change) {
      auto emitter = [weakSelf emitter];
      if (emitter) {
        emitter->onExpandedChange(CylTagListViewEventEmitter::OnExpandedChange{[change[@"section"] intValue], [change[@"expanded"] boolValue]});
      }
    };
    _view.onSelection = ^(NSArray<NSDictionary<NSString *, id> *> *items) {
      auto emitter = [weakSelf emitter];
      if (emitter) {
        NSData *data = [NSJSONSerialization dataWithJSONObject:items options:0 error:nil];
        NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        emitter->onSelectionChange(CylTagListViewEventEmitter::OnSelectionChange{std::string(json.UTF8String)});
      }
    };
    _view.onContentHeight = ^(double height) {
      auto emitter = [weakSelf emitter];
      if (emitter) {
        emitter->onContentHeightChange(CylTagListViewEventEmitter::OnContentHeightChange{height});
      }
    };
    self.contentView = _view;
  }
  return self;
}

- (std::shared_ptr<const CylTagListViewEventEmitter>)emitter
{
  return std::static_pointer_cast<const CylTagListViewEventEmitter>(_eventEmitter);
}

- (void)updateProps:(Props::Shared const &)props oldProps:(Props::Shared const &)oldProps
{
  const auto &newViewProps = *std::static_pointer_cast<CylTagListViewProps const>(props);
  // Before the configuration: the first one makes the list, whose icons then start with this mode.
  [_view setAnimationContentMode:[NSString stringWithUTF8String:newViewProps.animationContentMode.c_str()]];
  [_view setConfigurationJSON:[NSString stringWithUTF8String:newViewProps.configuration.c_str()]];
  [_view setAnimationSpeed:newViewProps.animationSpeed];
  [_view setAnimationLoops:newViewProps.animationLoops];
  [_view setBottomOverlayInset:newViewProps.bottomOverlayInset];
  [super updateProps:props oldProps:oldProps];
}

- (void)updateEventEmitter:(EventEmitter::Shared const &)eventEmitter
{
  [super updateEventEmitter:eventEmitter];
  // The first layout can come before the event emitter: its height event was dropped, so send it again.
  [_view resendContentHeight];
}

- (void)handleCommand:(const NSString *)commandName args:(const NSArray *)args
{
  RCTCylTagListViewHandleCommand(self, commandName, args);
}

- (void)playAll
{
  [_view playAll];
}

@end
