#import <Foundation/Foundation.h>
#import "TGPrepaidGiveawaysBridge.h"

@class TDPrepaidGiveaway;

@protocol TGPrepaidGiveawaysListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDPrepaidGiveaway *)model;

@end

@interface TGPrepaidGiveawaysListItem : NSObject <TGPrepaidGiveawaysItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long giveawayId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDPrepaidGiveaway *model;

@end

@interface TGPrepaidGiveawaysListBridge : NSObject <TGPrepaidGiveawaysBridge>

@property (nonatomic, weak) id<TGPrepaidGiveawaysListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
