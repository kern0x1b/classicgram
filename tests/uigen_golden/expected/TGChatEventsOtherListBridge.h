#import <Foundation/Foundation.h>
#import "TGChatEventsOtherBridge.h"

@class NSDictionary;

@protocol TGChatEventsOtherListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;

@end

@interface TGChatEventsOtherListItem : NSObject <TGChatEventsOtherItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGChatEventsOtherListBridge : NSObject <TGChatEventsOtherBridge>

@property (nonatomic, weak) id<TGChatEventsOtherListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
