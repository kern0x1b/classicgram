#import <Foundation/Foundation.h>
#import "TGChatEventsFilterContent.h"

@protocol TGChatEventsFilterItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isCheck;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatEventsFilterBridge <NSObject>

- (TGChatEventsFilterContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canDone;
- (BOOL)hasAdmins;
- (void)cancelPressed;
- (void)donePressed;
- (void)selectItem:(id<TGChatEventsFilterItem>)item;
- (void)toggleItem:(id<TGChatEventsFilterItem>)item on:(BOOL)on;

@end
