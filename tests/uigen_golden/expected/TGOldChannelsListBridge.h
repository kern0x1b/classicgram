#import <Foundation/Foundation.h>
#import "TGOldChannelsBridge.h"

@class NSDictionary;

@protocol TGOldChannelsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;

@end

@interface TGOldChannelsListItem : NSObject <TGOldChannelsItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGOldChannelsListBridge : NSObject <TGOldChannelsBridge>

@property (nonatomic, weak) id<TGOldChannelsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
