#import <Foundation/Foundation.h>
#import "TGChatEventsScreen.h"

@class TGChatEventsViewController;

@interface TGChatEventsDataSource : NSObject <TGChatEventsScreenSource>

@property (nonatomic, weak) TGChatEventsViewController *controller;
@property (nonatomic, assign, readonly) BOOL broadcastChannel;
@property (nonatomic, assign, readonly) CGFloat rowWidth;

- (void)start;
- (void)dismissActionSheet;

@end
