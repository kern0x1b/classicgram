#import <Foundation/Foundation.h>
#import "TGChatEventsOtherContent.h"

@protocol TGChatEventsOtherItem <NSObject>

@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatEventsOtherBridge <NSObject>

- (TGChatEventsOtherContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGChatEventsOtherItem>)item;

@end
