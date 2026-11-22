#import "TGChatHistoryCache.h"
#import "TGChatHistoryCacheFileName.h"
#import "TGNotificationCatalog.h"
#import "TGVersionedCache.h"
#import "TDLib.h"
#import <UIKit/UIKit.h>

const NSInteger TGChatHistoryCacheFormat = 1;

static const NSUInteger kChatHistoryCacheChats = 3;

static NSString *TGChatHistoryCacheDefaultDirectory(void) {
	return [NSSearchPathForDirectoriesInDomains(
		NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
}

static dispatch_queue_t TGChatHistoryCacheIOQueue(void) {
	static dispatch_queue_t queue = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		queue = dispatch_queue_create("TGChatHistoryCacheIO", DISPATCH_QUEUE_SERIAL);
	});
	return queue;
}

static NSArray *TGChatHistoryVolatileFileIdKeys(void) {
	return @[ @"coverFileId" ];
}

static id TGChatHistoryRawWithFileIdsStripped(id raw) {
	if ([raw isKindOfClass:NSArray.class]) {
		NSMutableArray *out = [NSMutableArray arrayWithCapacity:[raw count]];
		for (id item in raw)
			[out addObject:TGChatHistoryRawWithFileIdsStripped(item)];
		return out;
	}
	if (![raw isKindOfClass:NSDictionary.class])
		return raw;
	TDError *probeError = nil;
	BOOL isFile = [TDFile objectWithJSON:raw error:&probeError] != nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	for (NSString *key in raw) {
		if (isFile && [key isEqualToString:@"id"])
			continue;
		out[key] = TGChatHistoryRawWithFileIdsStripped(((NSDictionary *)raw)[key]);
	}
	return out;
}

static id TGChatHistoryMessageRestored(id message) {
	if (![message isKindOfClass:NSDictionary.class])
		return message;
	NSMutableDictionary *mutable = [message mutableCopy];
	for (NSString *key in TGChatHistoryVolatileFileIdKeys())
		[mutable removeObjectForKey:key];
	for (NSString *key in message) {
		TDError *probeError = nil;
		TDMessage *typed = [TDMessage objectWithJSON:message[key] error:&probeError];
		if (typed)
			mutable[key] = typed;
	}
	return mutable;
}

static NSDictionary *TGChatHistoryDecodedPayload(NSDictionary *stored) {
	NSMutableDictionary *decoded = [NSMutableDictionary dictionaryWithCapacity:stored.count];
	for (NSString *key in stored) {
		NSArray *messages = stored[key];
		if (![key isKindOfClass:NSString.class] || ![messages isKindOfClass:NSArray.class])
			continue;
		NSMutableArray *restored = [NSMutableArray arrayWithCapacity:messages.count];
		for (id message in messages)
			[restored addObject:TGChatHistoryMessageRestored(message)];
		decoded[key] = restored;
	}
	return decoded;
}

static id TGChatHistoryPlistSafe(id value) {
	if ([value isKindOfClass:TDMessage.class])
		return TGChatHistoryPlistSafe(TGChatHistoryRawWithFileIdsStripped(((TDMessage *)value).rawJSON));
	if ([value isKindOfClass:NSDictionary.class]) {
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		for (id key in value) {
			if (![key isKindOfClass:NSString.class])
				continue;
			id safe = TGChatHistoryPlistSafe(value[key]);
			if (safe)
				out[key] = safe;
		}
		return out;
	}
	if ([value isKindOfClass:NSArray.class]) {
		NSMutableArray *out = [NSMutableArray array];
		for (id item in value) {
			id safe = TGChatHistoryPlistSafe(item);
			if (safe)
				[out addObject:safe];
		}
		return out;
	}
	if ([value isKindOfClass:NSString.class] || [value isKindOfClass:NSNumber.class] ||
		[value isKindOfClass:NSData.class] || [value isKindOfClass:NSDate.class])
		return value;
	return nil;
}

@implementation TGChatHistoryCache {
	NSMutableDictionary *_messagesByKey;
	NSMutableArray *_keysByAge;
	BOOL _persistScheduled;
	BOOL _loadPending;
	dispatch_group_t _loadGroup;
	NSDictionary *_loadedStored;
	NSString *_directory;
	NSString *_scope;
	id _memoryWarningObserverToken;
	id _didEnterBackgroundObserverToken;
}

+ (instancetype)shared {
	static TGChatHistoryCache *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ shared = [[TGChatHistoryCache alloc] init]; });
	return shared;
}

- (instancetype)init {
	return [self initWithDirectory:TGChatHistoryCacheDefaultDirectory()];
}

- (instancetype)initWithDirectory:(NSString *)directory {
	self = [super init];
	if (!self)
		return nil;

	_directory = [directory copy];
	_messagesByKey = [NSMutableDictionary dictionary];
	_keysByAge = [NSMutableArray array];
	_loadGroup = dispatch_group_create();
	__weak typeof(self) weakSelf = self;
	_memoryWarningObserverToken = [TGApplicationDidReceiveMemoryWarning observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf clear];
	}];
	_didEnterBackgroundObserverToken = [TGApplicationDidEnterBackground observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf persist];
	}];
	[self scheduleLoad];
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (_memoryWarningObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_memoryWarningObserverToken];
	if (_didEnterBackgroundObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_didEnterBackgroundObserverToken];
}

- (NSString *)keyForChat:(int64_t)chatId thread:(int64_t)threadId {
	return [NSString stringWithFormat:@"%lld:%lld", chatId, threadId];
}

- (NSArray *)messagesForChat:(int64_t)chatId thread:(int64_t)threadId {
	[self mergeLoadedIfNeeded];
	return _messagesByKey[[self keyForChat:chatId thread:threadId]];
}

- (void)setMessages:(NSArray *)messages forChat:(int64_t)chatId thread:(int64_t)threadId {
	[self mergeLoadedIfNeeded];
	NSString *key = [self keyForChat:chatId thread:threadId];
	if (!messages.count) {
		[_messagesByKey removeObjectForKey:key];
		[_keysByAge removeObject:key];
		return;
	}

	_messagesByKey[key] = messages;
	[_keysByAge removeObject:key];
	[_keysByAge addObject:key];
	[self schedulePersist];

	while (_keysByAge.count > kChatHistoryCacheChats) {
		NSString *oldest = _keysByAge[0];
		[_keysByAge removeObjectAtIndex:0];
		[_messagesByKey removeObjectForKey:oldest];
	}
}

- (void)clear {
	[self mergeLoadedIfNeeded];
	[_messagesByKey removeAllObjects];
	[_keysByAge removeAllObjects];
}

- (void)setAccountScope:(NSString *)accountScope {
	NSString *next = accountScope.length ? [accountScope copy] : nil;
	if (next == _scope || [next isEqualToString:_scope])
		return;
	[self mergeLoadedIfNeeded];
	[self persist];
	[self clear];
	_scope = next;
	[self scheduleLoad];
}

- (NSString *)cachePath {
	return [_directory stringByAppendingPathComponent:TGChatHistoryCacheFileName(_scope)];
}

- (void)scheduleLoad {
	NSString *path = [self cachePath];
	_loadPending = YES;
	dispatch_group_enter(_loadGroup);
	dispatch_async(TGChatHistoryCacheIOQueue(), ^{
		NSDictionary *stored = TGVersionedPayloadAtPath(path, TGChatHistoryCacheFormat, @"chat history cache");
		_loadedStored = TGChatHistoryDecodedPayload(stored);
		dispatch_group_leave(_loadGroup);
	});
}

- (void)mergeLoadedIfNeeded {
	if (!_loadPending)
		return;
	dispatch_group_wait(_loadGroup, DISPATCH_TIME_FOREVER);
	_loadPending = NO;
	[self mergeStored:_loadedStored];
	_loadedStored = nil;
}

- (void)mergeStored:(NSDictionary *)stored {
	for (NSString *key in stored) {
		NSArray *messages = stored[key];
		if (![key isKindOfClass:NSString.class] || ![messages isKindOfClass:NSArray.class])
			continue;
		if (_keysByAge.count >= kChatHistoryCacheChats)
			break;
		_messagesByKey[key] = messages;
		[_keysByAge addObject:key];
	}
}

- (void)schedulePersist {
	if (_persistScheduled)
		return;
	_persistScheduled = YES;
	__weak TGChatHistoryCache *weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatHistoryCache *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf->_persistScheduled = NO;
			[strongSelf persist];
		});
}

- (void)persist {
	[self mergeLoadedIfNeeded];
	NSString *path = [self cachePath];
	if (!_messagesByKey.count) {
		dispatch_async(TGChatHistoryCacheIOQueue(), ^{
			[[NSFileManager defaultManager] removeItemAtPath:path error:nil];
		});
		return;
	}

	NSMutableDictionary *snapshot = [NSMutableDictionary dictionaryWithCapacity:_messagesByKey.count];
	for (NSString *key in _messagesByKey)
		snapshot[key] = [_messagesByKey[key] copy];
	dispatch_async(TGChatHistoryCacheIOQueue(), ^{
		NSMutableDictionary *safe = [NSMutableDictionary dictionary];
		for (NSString *key in snapshot) {
			id messages = TGChatHistoryPlistSafe(snapshot[key]);
			if (messages)
				safe[key] = messages;
		}
		NSDictionary *envelope = TGVersionedEnvelopeForPayload(safe, TGChatHistoryCacheFormat);
		if (![envelope writeToFile:path atomically:YES])
			return;
		[[NSFileManager defaultManager] setAttributes:
				@{NSFileProtectionKey : NSFileProtectionCompleteUntilFirstUserAuthentication}
										 ofItemAtPath:path
												error:nil];
	});
}

@end
