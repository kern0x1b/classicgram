#import <Foundation/Foundation.h>
#import "TGCallDetailBridge.h"

@class TGCallHistoryItem;

@protocol TGCallDetailListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)peerName;
- (NSString *)kindText;
- (NSString *)callsHeader;
- (long long)userId;
- (void)confirmCall;
- (void)openConversation;
- (void)openProfile;

@end

@interface TGCallDetailListItem : NSObject <TGCallDetailItem>

@property (nonatomic, assign) BOOL answered;
@property (nonatomic, strong) id arrow;
@property (nonatomic, copy) NSString *dateText;
@property (nonatomic, assign) BOOL missed;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGCallHistoryItem *model;

@end

@interface TGCallDetailListBridge : NSObject <TGCallDetailBridge>

@property (nonatomic, weak) id<TGCallDetailListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
