#import <Foundation/Foundation.h>

@class TDStorageStatisticsFast;
@class TDStorageStatistics;
@class TDError;
@class TDDownloadedFileCounts;
@class TDFoundFileDownloads;

@interface TGStorageService : NSObject

+ (void)storageStatisticsFastWithCompletion:(void (^)(TDStorageStatisticsFast *statistics, TDError *error))completion;

+ (void)storageStatisticsWithChatLimit:(int32_t)chatLimit
							completion:(void (^)(TDStorageStatistics *statistics, TDError *error))completion;

+ (void)titlesForChatIds:(NSArray *)chatIds completion:(void (^)(NSDictionary *titles))completion;

+ (void)downloadTotalsWithCompletion:(void (^)(TDDownloadedFileCounts *counts, TDError *error))completion;

+ (NSDictionary *)cachePolicy;

+ (void)setCachePolicyMaxBytes:(long long)maxBytes
					ttlSeconds:(NSInteger)ttlSeconds
			   excludedChatIds:(NSArray *)excludedChatIds;

+ (void)applyCachePolicyMaxBytes:(long long)maxBytes
					  ttlSeconds:(NSInteger)ttlSeconds
				 excludedChatIds:(NSArray *)excludedChatIds
					  completion:(void (^)(long long freed))completion;

+ (void)applyPersistedCachePolicyWithCompletion:(void (^)(long long freed))completion;

+ (void)clearCacheCategories:(NSArray *)kinds
				  completion:(void (^)(long long freed))completion;

+ (void)clearAllCacheWithCompletion:(void (^)(long long freed))completion;

+ (void)clearCacheForChat:(int64_t)chatId
			   completion:(void (^)(long long freed))completion;

+ (void)optimizeStorageToSize:(long long)maxBytes
				   ttlSeconds:(NSInteger)ttlSeconds
		 immunityDelaySeconds:(NSInteger)immunityDelaySeconds
					fileTypes:(NSArray *)kinds
			  excludedChatIds:(NSArray *)excludedChatIds
				   completion:(void (^)(long long freed))completion;

+ (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^)(BOOL ok))completion;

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
