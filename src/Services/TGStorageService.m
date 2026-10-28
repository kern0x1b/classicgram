#import "TGStorageService.h"
#import "TGClient+Storage.h"
#import "TGClient+ChatList.h"

@implementation TGStorageService

+ (void)storageStatisticsFastWithCompletion:(void (^)(TDStorageStatisticsFast *statistics, TDError *error))completion {
	[[TGClient shared] storageStatisticsFastWithCompletion:completion];
}

+ (void)storageStatisticsWithChatLimit:(int32_t)chatLimit
							completion:(void (^)(TDStorageStatistics *statistics, TDError *error))completion {
	[[TGClient shared] storageStatisticsWithChatLimit:chatLimit completion:completion];
}

+ (void)titlesForChatIds:(NSArray *)chatIds completion:(void (^)(NSDictionary *titles))completion {
	[[TGClient shared] titlesForChatIds:chatIds completion:completion];
}

+ (void)downloadTotalsWithCompletion:(void (^)(TDDownloadedFileCounts *counts, TDError *error))completion {
	[[TGClient shared] downloadTotalsWithCompletion:completion];
}

+ (NSDictionary *)cachePolicy {
	return [[TGClient shared] cachePolicy];
}

+ (void)setCachePolicyMaxBytes:(long long)maxBytes
					ttlSeconds:(NSInteger)ttlSeconds
			   excludedChatIds:(NSArray *)excludedChatIds {
	[[TGClient shared] setCachePolicyMaxBytes:maxBytes
								   ttlSeconds:ttlSeconds
							  excludedChatIds:excludedChatIds];
}

+ (void)applyCachePolicyMaxBytes:(long long)maxBytes
					  ttlSeconds:(NSInteger)ttlSeconds
				 excludedChatIds:(NSArray *)excludedChatIds
					  completion:(void (^)(long long freed))completion {
	[[TGClient shared] applyCachePolicyMaxBytes:maxBytes
									 ttlSeconds:ttlSeconds
								excludedChatIds:excludedChatIds
									 completion:completion];
}

+ (void)applyPersistedCachePolicyWithCompletion:(void (^)(long long freed))completion {
	[[TGClient shared] applyPersistedCachePolicyWithCompletion:completion];
}

+ (void)clearCacheCategories:(NSArray *)kinds
				  completion:(void (^)(long long freed))completion {
	[[TGClient shared] clearCacheCategories:kinds completion:completion];
}

+ (void)clearAllCacheWithCompletion:(void (^)(long long freed))completion {
	[[TGClient shared] clearAllCacheWithCompletion:completion];
}

+ (void)clearCacheForChat:(int64_t)chatId
			   completion:(void (^)(long long freed))completion {
	[[TGClient shared] clearCacheForChat:chatId completion:completion];
}

+ (void)optimizeStorageToSize:(long long)maxBytes
				   ttlSeconds:(NSInteger)ttlSeconds
		 immunityDelaySeconds:(NSInteger)immunityDelaySeconds
					fileTypes:(NSArray *)kinds
			  excludedChatIds:(NSArray *)excludedChatIds
				   completion:(void (^)(long long freed))completion {
	[[TGClient shared] optimizeStorageToSize:maxBytes
								  ttlSeconds:ttlSeconds
						immunityDelaySeconds:immunityDelaySeconds
								   fileTypes:kinds
							 excludedChatIds:excludedChatIds
								  completion:completion];
}

+ (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^)(BOOL ok))completion {
	TGClient *client = [TGClient shared];
	[client clearAllDraftMessagesExcludingSecretChats:excludeSecretChats
										   completion:completion];
}

+ (void)setAllDownloadsPaused:(BOOL)paused {
	[[TGClient shared] setAllDownloadsPaused:paused];
}

+ (void)downloadsWithQuery:(NSString *)query
				onlyActive:(BOOL)onlyActive
			 onlyCompleted:(BOOL)onlyCompleted
					offset:(NSString *)offset
					 limit:(int32_t)limit
				completion:(void (^)(TDFoundFileDownloads *found,
							   TDError *error))completion {
	[[TGClient shared] downloadsWithQuery:query
							   onlyActive:onlyActive
							onlyCompleted:onlyCompleted
								   offset:offset
									limit:limit
							   completion:completion];
}

+ (void)suggestedFileNameForFile:(long long)fileId
					 inDirectory:(NSString *)directory
					  completion:(void (^)(NSString *name))completion {
	[[TGClient shared] suggestedFileNameForFile:fileId
									inDirectory:directory
									 completion:completion];
}

+ (void)clearDownloadsOnlyActive:(BOOL)onlyActive
				   onlyCompleted:(BOOL)onlyCompleted
				 deleteFromCache:(BOOL)deleteFromCache {
	[[TGClient shared] clearDownloadsOnlyActive:onlyActive
								  onlyCompleted:onlyCompleted
								deleteFromCache:deleteFromCache];
}

+ (void)setDownloadPaused:(BOOL)paused forFile:(long long)fileId {
	[[TGClient shared] setDownloadPaused:paused forFile:fileId];
}

+ (void)cancelDownloadFile:(long long)fileId onlyIfPending:(BOOL)onlyIfPending {
	[[TGClient shared] cancelDownloadFile:fileId onlyIfPending:onlyIfPending];
}

+ (void)removeFileFromDownloads:(long long)fileId deleteFromCache:(BOOL)deleteFromCache {
	[[TGClient shared] removeFileFromDownloads:fileId deleteFromCache:deleteFromCache];
}

+ (void)deleteCachedFile:(long long)fileId {
	[[TGClient shared] deleteCachedFile:fileId];
}

@end
