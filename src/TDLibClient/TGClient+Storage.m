#import "TGClient+Storage.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TDGetStorageStatistics.h"
#import "TDGetStorageStatisticsFast.h"
#import "TGClient+ChatList.h"
#import "TGLocalization.h"
#import "TGStorageCachePolicyLimits.h"
#import "TGAccountManager.h"
#import "TDCancelDownloadFile.h"
#import "TDRemoveAllFilesFromDownloads.h"
#import "TDToggleDownloadIsPaused.h"
#import "TDRemoveFileFromDownloads.h"
#import "TDToggleAllDownloadsArePaused.h"
#import "TDSearchFileDownloads.h"
#import "TDFoundFileDownloads.h"
#import "TDDownloadedFileCounts.h"
#import "TDOptimizeStorage.h"
#import "TDGetNetworkStatistics.h"
#import "TDDeleteFile.h"
#import "TDGetAutosaveSettings.h"
#import "TDSetAutosaveSettings.h"
#import "TDClearAutosaveSettingsExceptions.h"
#import "TDAutosaveSettings.h"
#import "TDAutosaveSettingsException.h"
#import "TDScopeAutosaveSettings.h"
#import "TDUpdateAutosaveSettings.h"
#import "TDAutosaveSettingsScopeChat.h"
#import "TDAutosaveSettingsScopePrivateChats.h"
#import "TDAutosaveSettingsScopeGroupChats.h"
#import "TDAutosaveSettingsScopeChannelChats.h"
#import "TDOk.h"
#import "TDSetAutoDownloadSettings.h"
#import "TDGetAutoDownloadSettingsPresets.h"
#import "TDAutoDownloadSettings.h"
#import "TDAutoDownloadSettingsPresets.h"
#import "TDNetworkType.h"
#import "TGAutoDownloadSettings.h"
#import "TGStorageClearing.h"
#import "TGStorageCachePolicy.h"

static NSDictionary *TGStorageDictionary(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSArray *TGStorageArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : [NSArray array];
}

static BOOL TGStorageFailed(NSDictionary *result) {
	return !TGStorageDictionary(result) ||
		[result[@"@type"] isEqualToString:@"error"];
}

static NSString *const TGStorageAutoDownloadSettingsDefaultsKey = @"TGStorageAutoDownloadSettings";

static NSString *const TGStorageLegacyAutoDownloadMirrorDefaultsKey = @"TGStorageAutoDownloadMirror";

static NSString *TGStorageCachePolicyDefaultsKey(void) {
	return [TGAccountManager defaultsKey:@"TGStorageCachePolicy"];
}

static NSString *TGStorageCachePolicyLastAppliedDefaultsKey(void) {
	return [TGAccountManager defaultsKey:@"TGStorageCachePolicyLastApplied"];
}
static const NSTimeInterval kStorageCachePolicyReapplyInterval = 24 * 60 * 60;

static TDAutosaveSettingsScope *TGStorageAutosaveScopeObject(TDAutosaveSettingsScopeKind kind) {
	switch (kind) {
		case TDAutosaveSettingsScopeKindAutosaveSettingsScopePrivateChats:
			return [[TDAutosaveSettingsScopePrivateChats alloc] init];
		case TDAutosaveSettingsScopeKindAutosaveSettingsScopeGroupChats:
			return [[TDAutosaveSettingsScopeGroupChats alloc] init];
		case TDAutosaveSettingsScopeKindAutosaveSettingsScopeChannelChats:
			return [[TDAutosaveSettingsScopeChannelChats alloc] init];
		case TDAutosaveSettingsScopeKindAutosaveSettingsScopeChat:
		case TDAutosaveSettingsScopeKindUnknown:
			return nil;
	}
	return nil;
}

static void TGStorageRememberAutoDownload(TDAutoDownloadSettings *settings, TDNetworkType *type) {
	NSString *name = TGAutoDownloadNetworkName(type);
	if (!name || !settings)
		return;
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSDictionary *stored = [defaults dictionaryForKey:TGStorageAutoDownloadSettingsDefaultsKey];
	NSMutableDictionary *mirror = stored ? [stored mutableCopy] : [NSMutableDictionary dictionary];
	mirror[name] = [settings jsonRepresentation];
	[defaults setObject:mirror forKey:TGStorageAutoDownloadSettingsDefaultsKey];
	[defaults synchronize];
}

@interface TGClient (StorageInternal)
- (void)optimizeStorageToSize:(long long)maxBytes
				   ttlSeconds:(NSInteger)ttlSeconds
		 immunityDelaySeconds:(NSInteger)immunityDelaySeconds
					fileTypes:(NSArray<TDFileType *> *)fileTypes
					  chatIds:(NSArray<NSNumber *> *)chatIds
			  excludedChatIds:(NSArray<NSNumber *> *)excludedChatIds
				   completion:(void (^)(long long, TDError *))completion;
- (void)storeAutosaveSettings:(TDScopeAutosaveSettings *)settings forScope:(TDAutosaveSettingsScopeKind)scope;
@end

@implementation TGClient (Storage)

#pragma mark - statistics

- (void)storageStatisticsFastWithCompletion:(void (^)(TDStorageStatisticsFast *, TDError *))completion {
	[self sendFunction:[[TDGetStorageStatisticsFast alloc] init] typedCompletion:completion];
}

- (void)storageStatisticsWithChatLimit:(int32_t)chatLimit
							completion:(void (^)(TDStorageStatistics *, TDError *))completion {
	[self sendFunction:[[TDGetStorageStatistics alloc] initWithChatLimit:chatLimit] typedCompletion:completion];
}

#pragma mark - clearing

- (void)optimizeStorageToSize:(long long)maxBytes
				   ttlSeconds:(NSInteger)ttlSeconds
		 immunityDelaySeconds:(NSInteger)immunityDelaySeconds
					fileTypes:(NSArray<TDFileType *> *)fileTypes
					  chatIds:(NSArray<NSNumber *> *)chatIds
			  excludedChatIds:(NSArray<NSNumber *> *)excludedChatIds
				   completion:(void (^)(long long, TDError *))completion {
	[self sendFunction:[[TDOptimizeStorage alloc] initWithSize:maxBytes
														   ttl:(int32_t)ttlSeconds
														 count:-1
												 immunityDelay:(int32_t)immunityDelaySeconds
													 fileTypes:fileTypes
													   chatIds:chatIds
												excludeChatIds:TGStorageArray(excludedChatIds)
									returnDeletedFileStatistics:YES
													 chatLimit:0]
		typedCompletion:^(TDStorageStatistics *statistics, TDError *error) {
			if (completion)
				completion(error ? 0 : TGStorageFreedBytes(statistics), error);
		}];
}

- (void)clearCacheCategories:(NSArray<TDFileType *> *)fileTypes
				  completion:(void (^)(long long, TDError *))completion {
	if (!fileTypes.count) {
		if (completion)
			completion(0, nil);
		return;
	}
	[self optimizeStorageToSize:0
					 ttlSeconds:0
		   immunityDelaySeconds:0
					  fileTypes:fileTypes
						chatIds:@[]
				excludedChatIds:@[]
					 completion:completion];
}

- (void)clearAllCacheWithCompletion:(void (^)(long long, TDError *))completion {
	[self optimizeStorageToSize:0
					 ttlSeconds:0
		   immunityDelaySeconds:0
					  fileTypes:TGStorageAllFileTypes()
						chatIds:@[]
				excludedChatIds:@[]
					 completion:completion];
}

- (void)clearCacheForChat:(int64_t)chatId
			   completion:(void (^)(long long, TDError *))completion {
	[self optimizeStorageToSize:0
					 ttlSeconds:0
		   immunityDelaySeconds:0
					  fileTypes:TGStorageAllFileTypes()
						chatIds:@[ @(chatId) ]
				excludedChatIds:@[]
					 completion:completion];
}

- (void)applyCachePolicyMaxBytes:(long long)maxBytes
					  ttlSeconds:(NSInteger)ttlSeconds
				 excludedChatIds:(NSArray *)excludedChatIds
					  completion:(void (^)(long long, TDError *))completion {
	TGStorageCachePolicyEffectiveLimits limits = TGStorageCachePolicyEffectiveLimitsForPolicy(maxBytes, ttlSeconds);
	if (!limits.shouldRun) {
		if (completion)
			completion(0, nil);
		return;
	}
	[self optimizeStorageToSize:limits.effectiveMaxBytes
					 ttlSeconds:limits.effectiveTTLSeconds
		   immunityDelaySeconds:60 * 60
					  fileTypes:TGStorageUserMediaFileTypes()
						chatIds:@[]
				excludedChatIds:excludedChatIds
					 completion:completion];
}

- (void)deleteCachedFile:(long long)fileId {
	[self sendFunction:[[TDDeleteFile alloc] initWithFileId:(int32_t)fileId] typedCompletion:nil];
}

#pragma mark - downloads

- (void)cancelDownloadFile:(long long)fileId onlyIfPending:(BOOL)onlyIfPending {
	[self sendFunction:[[TDCancelDownloadFile alloc] initWithFileId:(int32_t)fileId onlyIfPending:onlyIfPending]
		typedCompletion:nil];
}

- (void)clearDownloadsOnlyActive:(BOOL)onlyActive
				   onlyCompleted:(BOOL)onlyCompleted
				 deleteFromCache:(BOOL)deleteFromCache {
	[self sendFunction:[[TDRemoveAllFilesFromDownloads alloc] initWithOnlyActive:onlyActive
																   onlyCompleted:onlyCompleted
																 deleteFromCache:deleteFromCache]
		typedCompletion:nil];
}

- (void)setDownloadPaused:(BOOL)paused forFile:(long long)fileId {
	[self sendFunction:[[TDToggleDownloadIsPaused alloc] initWithFileId:(int32_t)fileId isPaused:paused]
		typedCompletion:nil];
}

- (void)removeFileFromDownloads:(long long)fileId deleteFromCache:(BOOL)deleteFromCache {
	[self sendFunction:[[TDRemoveFileFromDownloads alloc] initWithFileId:(int32_t)fileId deleteFromCache:deleteFromCache]
		typedCompletion:nil];
}

- (void)setAllDownloadsPaused:(BOOL)paused {
	[self sendFunction:[[TDToggleAllDownloadsArePaused alloc] initWithArePaused:paused]
		typedCompletion:nil];
}

- (void)downloadsWithQuery:(NSString *)query
				onlyActive:(BOOL)onlyActive
			 onlyCompleted:(BOOL)onlyCompleted
					offset:(NSString *)offset
					 limit:(int32_t)limit
				completion:(void (^ _Nullable)(TDFoundFileDownloads * _Nullable found, TDError * _Nullable error))completion {
	[self sendFunction:[[TDSearchFileDownloads alloc] initWithQuery:query
														 onlyActive:onlyActive
													  onlyCompleted:onlyCompleted
															 offset:offset
															  limit:limit]
		typedCompletion:completion];
}

#pragma mark - network usage

- (void)networkUsageOnlyCurrent:(BOOL)onlyCurrent
					 completion:(void (^)(TDNetworkStatistics *, TDError *))completion {
	[self sendFunction:[[TDGetNetworkStatistics alloc] initWithOnlyCurrent:onlyCurrent]
		typedCompletion:completion];
}

#pragma mark - auto-download

- (void)setAutoDownloadSettings:(TDAutoDownloadSettings *)settings
					 forNetwork:(TDNetworkType *)type
					 completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetAutoDownloadSettings alloc] initWithSettings:settings type:type]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (!error)
				TGStorageRememberAutoDownload(settings, type);
			if (completion)
				completion(error);
		}];
}

- (void)applyAutoDownloadSettings:(TDAutoDownloadSettings *)settings
					   toNetworks:(NSArray<TDNetworkType *> *)types
					   completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	if (!types.count) {
		if (completion)
			completion(nil);
		return;
	}
	__block NSUInteger remaining = types.count;
	__block TDError *firstError = nil;
	for (TDNetworkType *type in types) {
		[self setAutoDownloadSettings:settings forNetwork:type completion:^(TDError *error) {
			if (error && !firstError)
				firstError = error;
			remaining--;
			if (remaining > 0)
				return;
			if (completion)
				completion(firstError);
		}];
	}
}

- (TDAutoDownloadSettings *)autoDownloadSettingsForNetwork:(TDNetworkType *)type {
	NSString *name = TGAutoDownloadNetworkName(type);
	if (!name)
		return nil;
	NSDictionary *mirror = [[NSUserDefaults standardUserDefaults] dictionaryForKey:TGStorageAutoDownloadSettingsDefaultsKey];
	return [TDAutoDownloadSettings objectWithJSON:mirror[name]];
}

- (void)autoDownloadPresetNamed:(NSString *)name
					 completion:(void (^ _Nullable)(TDAutoDownloadSettings * _Nullable settings, TDError * _Nullable error))completion {
	[self sendFunction:[[TDGetAutoDownloadSettingsPresets alloc] init]
		typedCompletion:^(TDAutoDownloadSettingsPresets *presets, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			TDAutoDownloadSettings *settings = TGAutoDownloadPresetNamed(presets, name);
			completion(settings, settings ? nil : TGAutoDownloadMissingPresetError(name));
		}];
}

- (void)applyAutoDownloadPresetNamed:(NSString *)name
						  toNetworks:(NSArray<TDNetworkType *> *)types
						  completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	__weak typeof(self) weakSelf = self;
	[self autoDownloadPresetNamed:name completion:^(TDAutoDownloadSettings *settings, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[strongSelf applyAutoDownloadSettings:settings toNetworks:types completion:completion];
	}];
}

- (void)forgetAutoDownloadSettingsMirror {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:TGStorageAutoDownloadSettingsDefaultsKey];
	[defaults removeObjectForKey:TGStorageLegacyAutoDownloadMirrorDefaultsKey];
	[defaults synchronize];
}

- (void)migrateLegacyAutoDownloadMirror {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSDictionary *legacy = [defaults dictionaryForKey:TGStorageLegacyAutoDownloadMirrorDefaultsKey];
	if (!legacy)
		return;
	NSDictionary *stored = [defaults dictionaryForKey:TGStorageAutoDownloadSettingsDefaultsKey];
	[defaults setObject:TGAutoDownloadMirrorAfterLegacyMigration(stored, legacy) forKey:TGStorageAutoDownloadSettingsDefaultsKey];
	[defaults removeObjectForKey:TGStorageLegacyAutoDownloadMirrorDefaultsKey];
	[defaults synchronize];
}

#pragma mark - cache policy

- (TGStorageCachePolicy *)cachePolicy {
	NSDictionary *stored = [[NSUserDefaults standardUserDefaults] dictionaryForKey:TGStorageCachePolicyDefaultsKey()];
	return [TGStorageCachePolicy policyFromStoredValue:stored];
}

- (void)setCachePolicy:(TGStorageCachePolicy *)policy {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setObject:[policy storedValue] forKey:TGStorageCachePolicyDefaultsKey()];
	[defaults synchronize];
}

- (void)applyPersistedCachePolicyWithCompletion:(void (^)(long long, TDError *))completion {
	TGStorageCachePolicy *policy = [self cachePolicy];
	[self applyCachePolicyMaxBytes:policy.maxBytes
						ttlSeconds:policy.ttlSeconds
				   excludedChatIds:policy.excludedChatIds
						completion:completion];
}

- (void)applyPersistedCachePolicyIfDueWithCompletion:(void (^)(long long, TDError *))completion {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	NSTimeInterval last = [defaults doubleForKey:TGStorageCachePolicyLastAppliedDefaultsKey()];
	if (last > 0 && now - last < kStorageCachePolicyReapplyInterval) {
		if (completion)
			completion(0, nil);
		return;
	}
	[defaults setDouble:now forKey:TGStorageCachePolicyLastAppliedDefaultsKey()];
	[defaults synchronize];
	[self applyPersistedCachePolicyWithCompletion:completion];
}

#pragma mark - download totals

- (void)downloadTotalsWithCompletion:(void (^ _Nullable)(TDDownloadedFileCounts * _Nullable counts, TDError * _Nullable error))completion {
	[self sendFunction:[[TDSearchFileDownloads alloc] initWithQuery:@"" onlyActive:NO onlyCompleted:NO offset:@"" limit:1]
		typedCompletion:^(TDFoundFileDownloads *found, TDError *error) {
			if (completion)
				completion(found.totalCounts, error);
		}];
}

#pragma mark - autosave

- (void)autosaveSettingsWithCompletion:(void (^ _Nullable)(TDAutosaveSettings * _Nullable settings, TDError * _Nullable error))completion {
	[self sendFunction:[[TDGetAutosaveSettings alloc] init]
		typedCompletion:^(TDAutosaveSettings *settings, TDError *error) {
			if (completion)
				completion(settings, error);
		}];
}

- (void)setAutosaveSettings:(TDScopeAutosaveSettings *)settings
				   forScope:(TDAutosaveSettingsScopeKind)scope
				 completion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDSetAutosaveSettings alloc] initWithScope:TGStorageAutosaveScopeObject(scope)
														   settings:settings]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)clearAutosaveExceptionsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion {
	[self sendFunction:[[TDClearAutosaveSettingsExceptions alloc] init]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (!error)
				[self.autosaveExceptionsByChatId removeAllObjects];
			if (completion)
				completion(error);
		}];
}

- (void)storeAutosaveSettings:(TDScopeAutosaveSettings *)settings forScope:(TDAutosaveSettingsScopeKind)scope {
	if (settings)
		self.autosaveSettingsByScope[@(scope)] = settings;
	else
		[self.autosaveSettingsByScope removeObjectForKey:@(scope)];
}

- (void)loadAutosaveSettingsDefaults {
	__weak typeof(self) weakSelf = self;
	[self autosaveSettingsWithCompletion:^(TDAutosaveSettings *settings, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf || !settings)
			return;
		[strongSelf storeAutosaveSettings:settings.privateChatSettings
								 forScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopePrivateChats];
		[strongSelf storeAutosaveSettings:settings.groupSettings
								 forScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeGroupChats];
		[strongSelf storeAutosaveSettings:settings.channelSettings
								 forScope:TDAutosaveSettingsScopeKindAutosaveSettingsScopeChannelChats];
		[strongSelf.autosaveExceptionsByChatId removeAllObjects];
		for (TDAutosaveSettingsException *exception in settings.exceptions) {
			if (exception.settings)
				strongSelf.autosaveExceptionsByChatId[@(exception.chatId)] = exception.settings;
		}
	}];
}

- (void)applyAutosaveSettingsUpdate:(TDUpdateAutosaveSettings *)update {
	TDAutosaveSettingsScope *scope = update.scope;
	if (!scope)
		return;
	if (scope.kind == TDAutosaveSettingsScopeKindAutosaveSettingsScopeChat) {
		int64_t chatId = ((TDAutosaveSettingsScopeChat *)scope).chatId;
		if (update.settings)
			self.autosaveExceptionsByChatId[@(chatId)] = update.settings;
		else
			[self.autosaveExceptionsByChatId removeObjectForKey:@(chatId)];
		return;
	}
	[self storeAutosaveSettings:update.settings forScope:scope.kind];
}

- (TDScopeAutosaveSettings *)autosaveSettingsForScope:(TDAutosaveSettingsScopeKind)scope {
	return self.autosaveSettingsByScope[@(scope)];
}

- (TDAutosaveSettingsScopeKind)autosaveScopeForChat:(int64_t)chatId {
	NSDictionary *info = self.chatsById[@(chatId)];
	if ([info[@"isChannel"] boolValue])
		return TDAutosaveSettingsScopeKindAutosaveSettingsScopeChannelChats;
	if ([info[@"isGroup"] boolValue])
		return TDAutosaveSettingsScopeKindAutosaveSettingsScopeGroupChats;
	return TDAutosaveSettingsScopeKindAutosaveSettingsScopePrivateChats;
}

- (TDScopeAutosaveSettings *)autosaveExceptionForChat:(int64_t)chatId {
	return self.autosaveExceptionsByChatId[@(chatId)];
}

#pragma mark - file name helpers

- (void)suggestedFileNameForFile:(long long)fileId
					 inDirectory:(NSString *)directory
					  completion:(void (^)(NSString *))completion {
	[self request:@{
		@"@type" : @"getSuggestedFileName",
		@"file_id" : @(fileId),
		@"directory" : directory ?: @"",
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		NSString *text = TGStorageFailed(result) ? nil : result[@"text"];
		completion([text isKindOfClass:[NSString class]] ? text : nil);
	}];
}

@end
