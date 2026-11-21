#import <Foundation/Foundation.h>
#import "TGStorageBridge.h"

@class NSDictionary;

@protocol TGStorageListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectChatRowsModel:(NSDictionary *)model;
- (void)selectClearRowsModel:(NSDictionary *)model;
- (void)selectTypeRowsModel:(NSDictionary *)model;
- (long long)diskTotal;
- (long long)diskFree;
- (id)diskTelegramBytes;
- (BOOL)statisticsFailed;
- (BOOL)detailFailed;
- (BOOL)showsRetry;
- (BOOL)isBusy;
- (BOOL)isWorking;
- (BOOL)clearingDrafts;
- (NSString *)sizeText;
- (NSString *)filesText;
- (NSString *)totalText;
- (NSString *)freeText;
- (BOOL)hasOverview;
- (BOOL)showsStatistics;
- (BOOL)showsChatSection;
- (NSString *)keepMediaText;
- (NSString *)maxCacheText;
- (BOOL)policyEnabled;
- (NSString *)downloadsDetailText;
- (BOOL)canClear;
- (void)clearEverythingPressed;
- (void)keepMediaPressed;
- (void)maxCachePressed;
- (void)openDownloads;
- (void)retryPressed;

@end

@interface TGStorageListItem : NSObject <TGStorageItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isDrafts;
@property (nonatomic, assign) BOOL isEmpty;
@property (nonatomic, assign) BOOL isEntry;
@property (nonatomic, assign) BOOL isFileActive;
@property (nonatomic, assign) BOOL isFileInactive;
@property (nonatomic, assign) BOOL isIndexing;
@property (nonatomic, assign) BOOL isPlain;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGStorageListBridge : NSObject <TGStorageBridge>

@property (nonatomic, weak) id<TGStorageListHandler> handler;
@property (nonatomic, copy) NSArray *chatRowsModels;
@property (nonatomic, copy) NSArray *clearRowsModels;
@property (nonatomic, copy) NSArray *typeRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
