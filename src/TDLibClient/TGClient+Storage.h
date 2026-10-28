#import "TGClient.h"
#import "TDAutosaveSettingsScope.h"

@class TDStorageStatisticsFast;
@class TDStorageStatistics;
@class TDError;
@class TDDownloadedFileCounts;
@class TDFoundFileDownloads;
@class TDFileType;
@class TDNetworkStatistics;
@class TDAutosaveSettings;
@class TDScopeAutosaveSettings;
@class TDUpdateAutosaveSettings;
@class TDAutoDownloadSettings;
@class TDNetworkType;
@class TDAutoDownloadSettingsPresets;
@class TGStorageCachePolicy;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Storage)

#pragma mark - statistics

- (void)storageStatisticsFastWithCompletion:(void (^ _Nullable)(TDStorageStatisticsFast * _Nullable statistics, TDError * _Nullable error))completion;

- (void)storageStatisticsWithChatLimit:(int32_t)chatLimit
							completion:(void (^ _Nullable)(TDStorageStatistics * _Nullable statistics, TDError * _Nullable error))completion;

#pragma mark - clearing

- (void)clearCacheCategories:(NSArray<TDFileType *> *)fileTypes
				  completion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

- (void)clearAllCacheWithCompletion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

- (void)clearCacheForChat:(int64_t)chatId
			   completion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

- (void)applyCachePolicyMaxBytes:(long long)maxBytes
					  ttlSeconds:(NSInteger)ttlSeconds
				 excludedChatIds:(NSArray * _Nullable)excludedChatIds
					  completion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

- (void)deleteCachedFile:(long long)fileId;

#pragma mark - downloads

- (void)cancelDownloadFile:(long long)fileId onlyIfPending:(BOOL)onlyIfPending;

- (void)clearDownloadsOnlyActive:(BOOL)onlyActive
				   onlyCompleted:(BOOL)onlyCompleted
				 deleteFromCache:(BOOL)deleteFromCache;

- (void)setDownloadPaused:(BOOL)paused forFile:(long long)fileId;

- (void)removeFileFromDownloads:(long long)fileId deleteFromCache:(BOOL)deleteFromCache;

- (void)setAllDownloadsPaused:(BOOL)paused;

- (void)downloadsWithQuery:(NSString *)query
				onlyActive:(BOOL)onlyActive
			 onlyCompleted:(BOOL)onlyCompleted
					offset:(NSString *)offset
					 limit:(int32_t)limit
				completion:(void (^ _Nullable)(TDFoundFileDownloads * _Nullable found, TDError * _Nullable error))completion;

- (void)downloadTotalsWithCompletion:(void (^ _Nullable)(TDDownloadedFileCounts * _Nullable counts, TDError * _Nullable error))completion;

#pragma mark - network usage

- (void)networkUsageOnlyCurrent:(BOOL)onlyCurrent
					 completion:(void (^ _Nullable)(TDNetworkStatistics * _Nullable statistics, TDError * _Nullable error))completion;

#pragma mark - auto-download

- (void)setAutoDownloadSettings:(TDAutoDownloadSettings *)settings
					 forNetwork:(TDNetworkType *)type
					 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)applyAutoDownloadSettings:(TDAutoDownloadSettings *)settings
					   toNetworks:(NSArray<TDNetworkType *> *)types
					   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (TDAutoDownloadSettings * _Nullable)autoDownloadSettingsForNetwork:(TDNetworkType * _Nullable)type;

- (void)autoDownloadPresetNamed:(NSString *)name
					 completion:(void (^ _Nullable)(TDAutoDownloadSettings * _Nullable settings, TDError * _Nullable error))completion;

- (void)applyAutoDownloadPresetNamed:(NSString *)name
						  toNetworks:(NSArray<TDNetworkType *> *)types
						  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)forgetAutoDownloadSettingsMirror;

- (void)migrateLegacyAutoDownloadMirror;

#pragma mark - cache policy

- (TGStorageCachePolicy *)cachePolicy;

- (void)setCachePolicy:(TGStorageCachePolicy *)policy;

- (void)applyPersistedCachePolicyWithCompletion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

- (void)applyPersistedCachePolicyIfDueWithCompletion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

#pragma mark - autosave

- (void)autosaveSettingsWithCompletion:(void (^ _Nullable)(TDAutosaveSettings * _Nullable settings, TDError * _Nullable error))completion;

- (void)setAutosaveSettings:(TDScopeAutosaveSettings *)settings
				   forScope:(TDAutosaveSettingsScopeKind)scope
				 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)clearAutosaveExceptionsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)loadAutosaveSettingsDefaults;
- (void)applyAutosaveSettingsUpdate:(TDUpdateAutosaveSettings *)update;
- (TDScopeAutosaveSettings *)autosaveSettingsForScope:(TDAutosaveSettingsScopeKind)scope;
- (TDAutosaveSettingsScopeKind)autosaveScopeForChat:(int64_t)chatId;
- (TDScopeAutosaveSettings *)autosaveExceptionForChat:(int64_t)chatId;

#pragma mark - file name helpers

- (void)suggestedFileNameForFile:(long long)fileId
					 inDirectory:(NSString *)directory
					  completion:(void (^ _Nullable)(NSString *name))completion;

@end

NS_ASSUME_NONNULL_END
