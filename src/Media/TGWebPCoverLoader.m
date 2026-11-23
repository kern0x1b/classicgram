#import "TGWebPCoverLoader.h"

@interface TGWebPCoverPending : NSObject
@property (nonatomic, strong) NSMutableArray *completions;
@end

@implementation TGWebPCoverPending
@end

@interface TGWebPCoverLoader () {
	NSMutableSet *_inFlight;
	NSMutableDictionary *_pending;
	TGWebPCoverPathLoader _pathLoader;
	TGWebPImageRender _render;
	TGWebPDecodeToken *_token;
	CGFloat _scale;
}
- (void)startFileId:(long long)fileId side:(CGFloat)side key:(NSString *)key completion:(TGWebPCoverCompletion)completion;
- (void)finishKey:(NSString *)key image:(UIImage *)image deliver:(BOOL)deliver;
@end

@implementation TGWebPCoverLoader

- (instancetype)initWithInFlight:(NSMutableSet *)inFlight
                      pathLoader:(TGWebPCoverPathLoader)pathLoader
                           scale:(CGFloat)scale
                          render:(TGWebPImageRender)render {
	self = [super init];
	if (self) {
		_inFlight = inFlight;
		_pathLoader = [pathLoader copy];
		_render = [render copy];
		_scale = scale;
		_token = [[TGWebPDecodeToken alloc] init];
		_pending = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)loadFileId:(long long)fileId side:(CGFloat)side key:(NSString *)key completion:(TGWebPCoverCompletion)completion {
	TGWebPCoverCompletion delivery = [completion copy];
	if (!key.length || !delivery)
		return;
	if ([NSThread isMainThread]) {
		[self startFileId:fileId side:side key:key completion:delivery];
		return;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		[self startFileId:fileId side:side key:key completion:delivery];
	});
}

- (void)startFileId:(long long)fileId side:(CGFloat)side key:(NSString *)key completion:(TGWebPCoverCompletion)completion {
	if (![_token isValid])
		return;
	TGWebPCoverPending *pending = _pending[key];
	if (pending) {
		[pending.completions addObject:completion];
		return;
	}
	if ([_inFlight containsObject:key] || !_pathLoader)
		return;
	[_inFlight addObject:key];
	pending = [[TGWebPCoverPending alloc] init];
	pending.completions = [NSMutableArray arrayWithObject:completion];
	_pending[key] = pending;

	__weak typeof(self) weakSelf = self;
	_pathLoader(fileId, ^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		dispatch_async(dispatch_get_main_queue(), ^{
			TGWebPCoverPending *current = strongSelf->_pending[key];
			if (!current)
				return;
			if (!path || ![strongSelf->_token isValid]) {
				[strongSelf finishKey:key image:nil deliver:NO];
				return;
			}
			__weak typeof(strongSelf) loader = strongSelf;
			TGWebPDecodeAndScale(path, side, strongSelf->_scale, strongSelf->_render, strongSelf->_token, ^(UIImage *image) {
				__strong typeof(loader) decodingLoader = loader;
				if (!decodingLoader)
					return;
				dispatch_async(dispatch_get_main_queue(), ^{
					[decodingLoader finishKey:key image:image deliver:YES];
				});
			});
		});
	});
}

- (void)finishKey:(NSString *)key image:(UIImage *)image deliver:(BOOL)deliver {
	TGWebPCoverPending *pending = _pending[key];
	if (!pending)
		return;
	[_pending removeObjectForKey:key];
	[_inFlight removeObject:key];
	if (!deliver || !image || ![_token isValid])
		return;
	for (TGWebPCoverCompletion completion in pending.completions)
		completion(image);
}

- (void)invalidate {
	[_token invalidate];
	for (NSString *key in [_pending.allKeys copy])
		[self finishKey:key image:nil deliver:NO];
}

@end
