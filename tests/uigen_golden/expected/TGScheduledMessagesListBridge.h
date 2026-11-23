#import <Foundation/Foundation.h>
#import "TGScheduledMessagesBridge.h"

@class NSDictionary;

@protocol TGScheduledMessagesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)footerText;

@end

@interface TGScheduledMessagesListItem : NSObject <TGScheduledMessagesItem>

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGScheduledMessagesListBridge : NSObject <TGScheduledMessagesBridge>

@property (nonatomic, weak) id<TGScheduledMessagesListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
