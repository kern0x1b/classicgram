#import <Foundation/Foundation.h>
#import "TGChatListLayoutContent.h"

@protocol TGChatListLayoutItem <NSObject>

@property (nonatomic, readonly, copy) NSString *layoutId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatListLayoutBridge <NSObject>

- (TGChatListLayoutContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGChatListLayoutItem>)item;

@end
