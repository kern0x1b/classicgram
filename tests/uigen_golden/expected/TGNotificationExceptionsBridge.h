#import <Foundation/Foundation.h>
#import "TGNotificationExceptionsContent.h"

@protocol TGNotificationExceptionsItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGNotificationExceptionsBridge <NSObject>

- (TGNotificationExceptionsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)exceptionsFooter;
- (BOOL)isLoading;
- (BOOL)loadFailedNotice;
- (void)removeExceptionAt:(NSInteger)value;
- (void)selectItem:(id<TGNotificationExceptionsItem>)item;

@end
