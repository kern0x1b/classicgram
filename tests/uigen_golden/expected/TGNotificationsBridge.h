#import <Foundation/Foundation.h>
#import "TGNotificationsContent.h"

@protocol TGNotificationsItem <NSObject>

@property (nonatomic, readonly, assign) NSInteger choiceCurrent;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isPoll;
@property (nonatomic, readonly, assign) BOOL isSource;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, copy) NSString *rowId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGNotificationsBridge <NSObject>

- (TGNotificationsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)resetAllNotificationsWithCompletion:(void (^)(BOOL success))completion;
- (void)setPollVoteSource:(NSInteger)value;
- (void)setReactionSource:(NSInteger)value;
- (void)selectItem:(id<TGNotificationsItem>)item;
- (void)toggleItem:(id<TGNotificationsItem>)item on:(BOOL)on;

@end
