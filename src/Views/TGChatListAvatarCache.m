#import "TGChatListAvatarCache.h"
#import "TGChatListHelpers.h"
#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGDiskCache.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"
#import "TGImageRender.h"
#import "TGSettingsService.h"

@interface TGChatListFirstAvatarStore : NSObject

@property (nonatomic, strong, readonly) NSMutableDictionary *images;
@property (nonatomic, strong, readonly) NSMutableSet *pending;
@property (nonatomic, strong, readonly) NSMutableArray *waiters;
@property (nonatomic, assign) BOOL finished;

+ (instancetype)shared;

@end

@implementation TGChatListFirstAvatarStore

+ (instancetype)shared {
	static TGChatListFirstAvatarStore *store = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		store = [[TGChatListFirstAvatarStore alloc] init];
	});
	return store;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_images = [NSMutableDictionary dictionary];
		_pending = [NSMutableSet set];
		_waiters = [NSMutableArray array];
	}
	return self;
}

@end

static UIImage *TGChatListRoundedImageOfSide(UIImage *source, CGFloat side, CGFloat scale) {
	if (!source || side < 1)
		return source;
	CGSize size = source.size;
	if (size.width < 1 || size.height < 1)
		return source;
	CGRect box = CGRectMake(0, 0, side, side);
	UIImage *rounded = TGRenderImage(box.size, NO, scale, ^{
		[[UIBezierPath bezierPathWithRoundedRect:box
									cornerRadius:kAvatarRadius * side / kAvatar] addClip];
		CGFloat factor = MAX(side / size.width, side / size.height);
		CGSize drawn = CGSizeMake(size.width * factor, size.height * factor);
		[source drawInRect:CGRectMake((side - drawn.width) / 2,
							   (side - drawn.height) / 2,
							   drawn.width, drawn.height)];
	});
	return rounded ?: source;
}

static NSString *TGChatListDiskKey(NSString *avatarKey) {
	if (!avatarKey.length || [avatarKey hasPrefix:@"session"])
		return nil;
	return [NSString stringWithFormat:@"chatavatar_%@_%d", avatarKey, (int)kAvatar];
}

NSString *TGAvatarKeyForChat(TDChat *chat) {
	NSString *stable = TGChatPhotoKey(chat);
	if (stable.length)
		return stable;
	NSNumber *fileId = TGChatPhotoFileId(chat, [TGSettingsService savedMessagesChatId]);
	if (fileId)
		return [NSString stringWithFormat:@"session%@", fileId];
	return nil;
}

NSString *TGAvatarKeyForPoster(NSDictionary *poster) {
	NSNumber *fileId = poster[@"photoFileId"];
	if ([fileId isKindOfClass:[NSNumber class]])
		return [NSString stringWithFormat:@"session%@", fileId];
	return nil;
}

@implementation TGChatListAvatarCache

- (instancetype)init {
	self = [super init];
	if (self) {
		_images = [NSMutableDictionary dictionary];
		_minis = [NSMutableDictionary dictionary];
		_requested = [NSMutableSet set];
		_inFlight = [NSMutableSet set];
		_failedOnce = [NSMutableSet set];
	}
	return self;
}

+ (UIImage *)roundedAvatarImage:(UIImage *)source {
	return TGChatListRoundedImageOfSide(source, kAvatar, 0.0f);
}

+ (UIImage *)roundedMiniAvatarImage:(UIImage *)source {
	if (!source)
		return source;
	CGSize size = source.size;
	CGFloat side = MIN(size.width, size.height);
	if (side < 1 || side >= kAvatar)
		return [self roundedAvatarImage:source];
	return TGChatListRoundedImageOfSide(source, side, source.scale);
}

+ (CGFloat)displayScale {
	CGFloat scale = [UIScreen mainScreen].scale;
	return scale < 1.0f ? 1.0f : scale;
}

+ (NSString *)diskKeyForAvatarKey:(NSString *)avatarKey {
	return TGChatListDiskKey(avatarKey);
}

+ (TGChatListFirstAvatarLookup)firstFrameImage:(UIImage **)image forAvatarKey:(NSString *)avatarKey {
	TGChatListFirstAvatarStore *store = [TGChatListFirstAvatarStore shared];
	@synchronized(store) {
		id entry = store.images[avatarKey];
		if ([entry isKindOfClass:[UIImage class]]) {
			*image = entry;
			return TGChatListFirstAvatarLookupReady;
		}
		if (!entry && [store.pending containsObject:avatarKey])
			return TGChatListFirstAvatarLookupPending;
		return TGChatListFirstAvatarLookupNone;
	}
}

+ (void)runWhenFirstFramePrefetched:(dispatch_block_t)block {
	TGChatListFirstAvatarStore *store = [TGChatListFirstAvatarStore shared];
	@synchronized(store) {
		if (!store.finished) {
			[store.waiters addObject:[block copy]];
			return;
		}
	}
	dispatch_async(dispatch_get_main_queue(), block);
}

@end

void TGChatListPrefetchFirstAvatars(NSArray<TDChat *> *chats) {
	NSUInteger limit = MIN(chats.count, (NSUInteger)(kAvatarPrefetchRows + 4));
	NSMutableArray *avatarKeys = [NSMutableArray arrayWithCapacity:limit];
	for (NSUInteger i = 0; i < limit; i++) {
		NSString *avatarKey = TGAvatarKeyForChat(chats[i]);
		if (TGChatListDiskKey(avatarKey).length)
			[avatarKeys addObject:avatarKey];
	}
	CGFloat scale = [TGChatListAvatarCache displayScale];
	TGChatListFirstAvatarStore *store = [TGChatListFirstAvatarStore shared];
	@synchronized(store) {
		[store.pending addObjectsFromArray:avatarKeys];
	}
	dispatch_async(TGImageDecodeQueue(), ^{
		NSMutableDictionary *decoded = [NSMutableDictionary dictionaryWithCapacity:avatarKeys.count];
		@autoreleasepool {
			for (NSString *avatarKey in avatarKeys) {
				UIImage *cached = [TGDiskCache imageForKey:TGChatListDiskKey(avatarKey) scale:scale];
				decoded[avatarKey] = [TGChatListAvatarCache roundedAvatarImage:cached] ?: [NSNull null];
			}
		}
		NSArray *waiters = nil;
		@synchronized(store) {
			[store.images addEntriesFromDictionary:decoded];
			[store.pending removeAllObjects];
			store.finished = YES;
			waiters = [store.waiters copy];
			[store.waiters removeAllObjects];
		}
		for (dispatch_block_t block in waiters)
			dispatch_async(dispatch_get_main_queue(), block);
	});
}
