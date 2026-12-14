#import "TGStorageChatViewController.h"
#import "TGStorageChatFields.h"
#import "TGStorageChatListBridge.h"
#import "TGStorageChatModels.h"
#import "TGByteFormat.h"
#import "TGStorageClearing.h"
#import "TGStorageKindName.h"
#import "TGStorageService.h"
#import "TGStorageUsage.h"
#import "TGStrings.h"
#import "TGTableKit.h"
#import "TDLib.h"

static const int32_t kTGStorageChatAllChatsLimit = INT32_MAX;

@interface TGStorageChatViewController () <TGStorageChatListHandler>
@property (nonatomic, strong) TGStorageChatListBridge *list;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, assign) long long bytes;
@property (nonatomic, assign) NSInteger files;
@property (nonatomic, assign) BOOL statsLoaded;
@property (nonatomic, assign) BOOL statsFailed;
@property (nonatomic, assign) BOOL working;
@property (nonatomic, strong) NSArray *typeSizes;
@property (nonatomic, copy) NSString *clearResult;
@property (nonatomic, copy) void (^didChange)(void);
@end

static const NSTimeInterval kStorageClearTimeout = 60.0;

@implementation TGStorageChatViewController

- (instancetype)initWithChatId:(int64_t)chatId chatTitle:(NSString *)chatTitle bytes:(long long)bytes didChange:(void (^)(void))didChange {
	TGStorageChatListBridge *list = [[TGStorageChatListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_chatId = chatId;
		_chatTitle = [chatTitle copy];
		_bytes = bytes;
		_didChange = [didChange copy];
		_typeSizes = @[];
	}
	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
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

- (void)loadModelsWithCompletion:(void (^)(TGStorageChatModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGStorageService storageStatisticsWithChatLimit:kTGStorageChatAllChatsLimit completion:^(TDStorageStatistics *statistics, TDError *error) {
		TGStorageChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.statsLoaded = YES;
		strongSelf.statsFailed = !statistics;
		if (!statistics) {
			strongSelf.typeSizes = @[];
			TGStorageChatModels *container = [[TGStorageChatModels alloc] init];
			container.models = @[];
			completion(container, [NSError errorWithDomain:@"TGStorageChatViewController" code:0 userInfo:nil]);
			return;
		}
		TDStorageStatisticsByChat *usage = TGStorageChatUsage(statistics, strongSelf.chatId);
		strongSelf.bytes = TGStorageChatUsageBytes(statistics, strongSelf.chatId);
		strongSelf.files = TGStorageChatUsageFiles(statistics, strongSelf.chatId);
		strongSelf.typeSizes = [strongSelf sortedTypeSizesFrom:TGStorageSizesByFileTypeAcrossChats(usage ? @[ usage ] : @[])];
		TGStorageChatModels *container = [[TGStorageChatModels alloc] init];
		container.models = strongSelf.typeSizes;
		completion(container, nil);
	}];
}

- (NSString *)screenTitle {
	return self.chatTitle.length ? self.chatTitle : TGStr_ChatList_UnnamedChat();
}

- (NSString *)sizeText {
	if (!self.statsLoaded || self.statsFailed)
		return @"";
	return TGMediaFormatBytes(self.bytes);
}

- (NSString *)fileCountText {
	if (!self.statsLoaded || self.statsFailed)
		return @"";
	return [NSString stringWithFormat:@"%ld", (long)self.files];
}

- (BOOL)showsStatistics {
	return !self.statsFailed;
}

- (BOOL)cacheIsLoading {
	return !self.statsLoaded;
}

- (BOOL)cacheLoadFailed {
	return self.statsFailed;
}

- (BOOL)canClear {
	return self.statsLoaded && !self.statsFailed && !self.working && self.bytes > 0;
}

- (void)retryPressed {
	self.statsLoaded = NO;
	self.statsFailed = NO;
	[self reload];
}

- (void)clearCacheWithCompletion:(void (^)(BOOL success))completion {
	self.working = YES;
	[self refreshScreen];
	[self performSelector:@selector(clearTimedOut) withObject:nil afterDelay:kStorageClearTimeout];
	__weak typeof(self) weakSelf = self;
	[TGStorageService clearCacheForChat:self.chatId completion:^(long long freed, TDError *error) {
		TGStorageChatViewController *strongSelf = weakSelf;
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
		[[TGTableKit environment] presentErrorText:strongSelf.clearResult];
		[strongSelf reload];
	}];
}

- (void)clearTimedOut {
	if (!self.working)
		return;
	self.working = NO;
	[self refreshScreen];
}

@end
