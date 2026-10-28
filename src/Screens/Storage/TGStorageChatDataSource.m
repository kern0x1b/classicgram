#import "TGStorageChatDataSource.h"
#import "TGByteFormat.h"
#import "TGDevice.h"
#import "TGStorageKindName.h"
#import "TGStorageClearing.h"
#import "TGStorageService.h"
#import "TGStorageUsage.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreenController.h"
#import "TDError.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"

static const int32_t kTGStorageChatAllChatsLimit = INT32_MAX;

@interface TGStorageChatDataSource ()
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL working;
@property (nonatomic, strong) NSArray *typeSizes;
@property (nonatomic, copy) NSString *clearResult;
@end

@implementation TGStorageChatDataSource

- (instancetype)init {
	self = [super init];
	if (self)
		_typeSizes = @[];
	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGStorageService storageStatisticsWithChatLimit:kTGStorageChatAllChatsLimit completion:^(TDStorageStatistics *statistics, TDError *error) {
		TGStorageChatDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.loadFailed = !statistics;
		if (!statistics) {
			strongSelf.typeSizes = @[];
			[strongSelf.controller refreshScreen];
			return;
		}
		TDStorageStatisticsByChat *usage = TGStorageChatUsage(statistics, strongSelf.chatId);
		strongSelf.bytes = TGStorageChatUsageBytes(statistics, strongSelf.chatId);
		strongSelf.files = TGStorageChatUsageFiles(statistics, strongSelf.chatId);
		strongSelf.typeSizes = [strongSelf sortedTypeSizesFrom:TGStorageSizesByFileTypeAcrossChats(usage ? @[ usage ] : @[])];
		[strongSelf.controller refreshScreen];
	}];
}

- (NSArray *)sortedTypeSizesFrom:(NSDictionary *)sizes {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSNumber *kind in sizes) {
		NSDictionary *entry = sizes[kind];
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		long long size = [entry[@"size"] longLongValue];
		if (size <= 0)
			continue;
		[rows addObject:@{@"title" : TGStorageFileTypeTitle(kind.integerValue),
			@"size" : @(size)}];
	}
	[rows sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
		long long sa = [a[@"size"] longLongValue];
		long long sb = [b[@"size"] longLongValue];
		if (sa == sb)
			return NSOrderedSame;
		return sa > sb ? NSOrderedAscending : NSOrderedDescending;
	}];
	return rows;
}

- (NSString *)screenTitle {
	return self.chatTitle.length ? self.chatTitle : TGStr_ChatList_UnnamedChat();
}

- (NSString *)sizeText {
	if (!self.loaded || self.loadFailed)
		return @"";
	return TGMediaFormatBytes(self.bytes);
}

- (NSString *)fileCountText {
	if (!self.loaded || self.loadFailed)
		return @"";
	return [NSString stringWithFormat:@"%ld", (long)self.files];
}

- (BOOL)showsStatistics {
	return !self.loadFailed;
}

- (void)retry {
	self.loaded = NO;
	self.loadFailed = NO;
	[self.controller refreshScreen];
	[self reload];
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (NSArray *)typeRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSUInteger index = 0;
	for (NSDictionary *entry in self.typeSizes) {
		NSString *identifier = [NSString stringWithFormat:@"type_%lu", (unsigned long)index];
		[rows addObject:[TGTableRow valueRowWithIdentifier:identifier
													 title:entry[@"title"]
													detail:TGMediaFormatBytes([entry[@"size"] longLongValue])
												  copyable:NO]];
		index++;
	}
	return rows;
}

- (BOOL)canClear {
	return self.loaded && !self.loadFailed && !self.working && self.bytes > 0;
}

- (NSString *)clearResultText {
	return self.clearResult;
}

- (void)clearCacheWithCompletion:(void (^)(BOOL success))completion {
	self.working = YES;
	[self.controller refreshScreen];
	[self performSelector:@selector(clearTimedOut) withObject:nil afterDelay:60.0];

	__weak typeof(self) weakSelf = self;
	[TGStorageService clearCacheForChat:self.chatId
							 completion:^(long long freed, TDError *error) {
								 TGStorageChatDataSource *strongSelf = weakSelf;
								 if (!strongSelf || !strongSelf.working)
									 return;
								 [NSObject cancelPreviousPerformRequestsWithTarget:strongSelf selector:@selector(clearTimedOut) object:nil];
								 strongSelf.working = NO;
								 strongSelf.bytes = error ? strongSelf.bytes : 0;
								 strongSelf.files = error ? strongSelf.files : 0;
								 strongSelf.typeSizes = error ? strongSelf.typeSizes : @[];
								 strongSelf.clearResult = TGStorageClearResultText(freed, error);
								 if (strongSelf.didChange)
									 strongSelf.didChange();
								 completion(error == nil);
								 [strongSelf reload];
							 }];
}

- (void)clearTimedOut {
	if (!self.working)
		return;
	self.working = NO;
	[self.controller refreshScreen];
}

@end
