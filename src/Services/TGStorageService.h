#import <Foundation/Foundation.h>

@class TDStorageStatisticsFast;
@class TDStorageStatistics;
@class TDError;
@class TDDownloadedFileCounts;
@class TDFoundFileDownloads;
@class TDFileType;
@class TGStorageCachePolicy;

@interface TGStorageService : NSObject

+ (void)storageStatisticsFastWithCompletion:(void (^)(TDStorageStatisticsFast *statistics, TDError *error))completion;

+ (void)storageStatisticsWithChatLimit:(int32_t)chatLimit
							completion:(void (^)(TDStorageStatistics *statistics, TDError *error))completion;

+ (void)titlesForChatIds:(NSArray *)chatIds completion:(void (^)(NSDictionary *titles, TDError *error))completion;

+ (void)downloadTotalsWithCompletion:(void (^)(TDDownloadedFileCounts *counts, TDError *error))completion;

+ (TGStorageCachePolicy *)cachePolicy;

+ (void)setCachePolicy:(TGStorageCachePolicy *)policy;

+ (void)applyCachePolicyMaxBytes:(long long)maxBytes
					  ttlSeconds:(NSInteger)ttlSeconds
				 excludedChatIds:(NSArray *)excludedChatIds
					  completion:(void (^)(long long freed, TDError *error))completion;

+ (void)applyPersistedCachePolicyWithCompletion:(void (^)(long long freed, TDError *error))completion;

+ (void)clearCacheCategories:(NSArray<TDFileType *> *)fileTypes
				  completion:(void (^)(long long freed, TDError *error))completion;

+ (void)clearAllCacheWithCompletion:(void (^)(long long freed, TDError *error))completion;

+ (void)clearCacheForChat:(int64_t)chatId
			   completion:(void (^)(long long freed, TDError *error))completion;

+ (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^)(TDError *error))completion;

+ (void)setAllDownloadsPaused:(BOOL)paused;

+ (void)downloadsWithQuery:(NSString *)query
				onlyActive:(BOOL)onlyActive
			 onlyCompleted:(BOOL)onlyCompleted
					offset:(NSString *)offset
					 limit:(int32_t)limit
				completion:(void (^)(TDFoundFileDownloads *found,
							   TDError *error))completion;

+ (void)suggestedFileNameForFile:(long long)fileId
					 inDirectory:(NSString *)directory
					  completion:(void (^)(NSString *name))completion;

+ (void)clearDownloadsOnlyActive:(BOOL)onlyActive
				   onlyCompleted:(BOOL)onlyCompleted
				 deleteFromCache:(BOOL)deleteFromCache;

+ (void)setDownloadPaused:(BOOL)paused forFile:(long long)fileId;

+ (void)cancelDownloadFile:(long long)fileId onlyIfPending:(BOOL)onlyIfPending;

+ (void)removeFileFromDownloads:(long long)fileId deleteFromCache:(BOOL)deleteFromCache;

+ (void)deleteCachedFile:(long long)fileId;

@end
