#import <Foundation/Foundation.h>
#import "TGPaidReactorsBridge.h"

@class TGReactionReactor;

@protocol TGPaidReactorsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)reactorsTitle;
- (void)close;

@end

@interface TGPaidReactorsListItem : NSObject <TGPaidReactorsItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, assign) BOOL isOther;
@property (nonatomic, assign) BOOL isUser;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TGReactionReactor *model;

@end

@interface TGPaidReactorsListBridge : NSObject <TGPaidReactorsBridge>

@property (nonatomic, weak) id<TGPaidReactorsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
