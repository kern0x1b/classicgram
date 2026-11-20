#import <Foundation/Foundation.h>
#import "TGNotificationExceptionsBridge.h"

@class NSDictionary;

@protocol TGNotificationExceptionsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (NSString *)exceptionsFooter;
- (BOOL)isLoading;
- (BOOL)loadFailedNotice;
- (void)removeExceptionAt:(NSInteger)value;

@end

@interface TGNotificationExceptionsListItem : NSObject <TGNotificationExceptionsItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGNotificationExceptionsListBridge : NSObject <TGNotificationExceptionsBridge>

@property (nonatomic, weak) id<TGNotificationExceptionsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
