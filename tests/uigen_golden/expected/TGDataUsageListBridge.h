#import <Foundation/Foundation.h>
#import "TGDataUsageBridge.h"

@class TGNetworkUsageBucket;

@protocol TGDataUsageListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (BOOL)loadFailed;
- (NSString *)resetResultText;
- (BOOL)hasUsage;
- (BOOL)isUsageLoading;
- (NSString *)resetFooter;
- (void)resetUsageWithCompletion:(void (^)(BOOL success))completion;
- (void)retryPressed;

@end

@interface TGDataUsageListItem : NSObject <TGDataUsageItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGDataUsageListBridge : NSObject <TGDataUsageBridge>

@property (nonatomic, weak) id<TGDataUsageListHandler> handler;
@property (nonatomic, copy) NSArray *callRowsModels;
@property (nonatomic, copy) NSArray *mediaRowsModels;
@property (nonatomic, copy) NSArray *totalRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
