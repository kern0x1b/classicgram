#import "TGRenderCache.h"

static NSCache *TGRenderCacheStore(void) {
	static NSCache *cache = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSCache alloc] init];
		cache.countLimit = 256;
	});
	return cache;
}

id TGRenderCacheValue(NSString *key, id (^produce)(void)) {
	if (!key)
		return produce();
	NSCache *cache = TGRenderCacheStore();
	id value = [cache objectForKey:key];
	if (value)
		return value;
	value = produce();
	if (value)
		[cache setObject:value forKey:key];
	return value;
}

void TGRenderCacheClear(void) {
	[TGRenderCacheStore() removeAllObjects];
}
