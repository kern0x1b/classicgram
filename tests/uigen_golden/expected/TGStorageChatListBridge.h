#import <Foundation/Foundation.h>
#import "TGStorageChatBridge.h"

@class NSDictionary;

@protocol TGStorageChatListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (BOOL)cacheIsLoading;
- (BOOL)cacheLoadFailed;
- (BOOL)canClear;
- (NSString *)fileCountText;
- (NSString *)screenTitle;
- (BOOL)showsStatistics;
- (NSString *)sizeText;
- (void)clearCacheWithCompletion:(void (^)(BOOL success))completion;
- (void)retryPressed;

@end

@interface TGStorageChatListItem : NSObject <TGStorageChatItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGStorageChatListBridge : NSObject <TGStorageChatBridge>

@property (nonatomic, weak) id<TGStorageChatListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
