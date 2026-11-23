#import <Foundation/Foundation.h>
#import "TGStorageContent.h"

@protocol TGStorageItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isDrafts;
@property (nonatomic, readonly, assign) BOOL isEmpty;
@property (nonatomic, readonly, assign) BOOL isEntry;
@property (nonatomic, readonly, assign) BOOL isFileActive;
@property (nonatomic, readonly, assign) BOOL isFileInactive;
@property (nonatomic, readonly, assign) BOOL isIndexing;
@property (nonatomic, readonly, assign) BOOL isPlain;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStorageBridge <NSObject>

- (TGStorageContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGStorageItem>)item;

@end
