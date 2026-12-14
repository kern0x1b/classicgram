#import "TGLottieAnimation.h"
#include <zlib.h>

@interface TGLottieAnimation ()
@property (nonatomic, strong) NSArray *reversedLayers;
@property (nonatomic, strong) NSDictionary *layersByIndex;
@property (nonatomic, assign) double inPoint;
@property (nonatomic, assign) double outPoint;
@property (nonatomic, assign) double frameRate;
@property (nonatomic, assign) CGSize canvas;
@end

static NSData *TGLottieGunzip(NSData *input) {
	if (!input.length)
		return nil;

	z_stream stream;
	memset(&stream, 0, sizeof(stream));
	stream.next_in = (Bytef *)input.bytes;
	stream.avail_in = (uInt)input.length;

	if (inflateInit2(&stream, 15 + 32) != Z_OK)
		return nil;

	NSMutableData *out = [NSMutableData dataWithLength:input.length * 8];
	int status;
	do {
		if (stream.total_out >= out.length)
			[out increaseLengthBy:input.length * 4];
		stream.next_out = (Bytef *)out.mutableBytes + stream.total_out;
		stream.avail_out = (uInt)(out.length - stream.total_out);
		status = inflate(&stream, Z_SYNC_FLUSH);
	} while (status == Z_OK);

	inflateEnd(&stream);
	if (status != Z_STREAM_END)
		return nil;

	[out setLength:stream.total_out];
	return out;
}

static NSArray *TGLottieNumbers(id v) {
	if ([v isKindOfClass:NSArray.class])
		return v;
	if ([v isKindOfClass:NSNumber.class])
		return @[ v ];
	return nil;
}

NSArray *TGLottieValueAt(NSDictionary *prop, double frame, NSMapTable *cursors) {
	if (![prop isKindOfClass:NSDictionary.class])
		return nil;

	id k = prop[@"k"];
	if (!k)
		return nil;

	if (![k isKindOfClass:NSArray.class] ||
		![[k firstObject] isKindOfClass:NSDictionary.class])
		return TGLottieNumbers(k);

	NSArray *keys = k;
	NSInteger count = keys.count;
	NSInteger start = 0;

	NSNumber *cached = cursors ? [cursors objectForKey:prop] : nil;
	if (cached) {
		NSInteger idx = cached.unsignedIntegerValue;
		if (idx < count) {
			NSDictionary *kf = keys[idx];
			if ([kf isKindOfClass:NSDictionary.class] && [kf[@"t"] doubleValue] <= frame)
				start = idx;
		}
	}

	NSDictionary *before = nil, *after = nil;
	NSInteger beforeIdx = 0;

	for (NSInteger i = start; i < count; i++) {
		NSDictionary *kf = keys[i];
		if (![kf isKindOfClass:NSDictionary.class])
			continue;
		double t = [kf[@"t"] doubleValue];
		if (t <= frame) {
			before = kf;
			beforeIdx = i;
		} else {
			after = kf;
			break;
		}
	}

	if (cursors && before)
		[cursors setObject:@(beforeIdx) forKey:prop];

	if (!before)
		return TGLottieNumbers([[keys firstObject] objectForKey:@"s"]);
	if (!after)
		return TGLottieNumbers(before[@"s"] ?: before[@"e"]);

	NSArray *from = TGLottieNumbers(before[@"s"]);
	NSArray *to = TGLottieNumbers(before[@"e"] ?: after[@"s"]);
	if (!from || !to)
		return from ?: to;

	double t0 = [before[@"t"] doubleValue];
	double t1 = [after[@"t"] doubleValue];
	double p = (t1 > t0) ? (frame - t0) / (t1 - t0) : 0.0;
	if (p < 0)
		p = 0;
	if (p > 1)
		p = 1;

	NSMutableArray *out = [NSMutableArray arrayWithCapacity:from.count];
	for (NSInteger i = 0; i < from.count; i++) {
		double a = [from[i] doubleValue];
		double b = (i < to.count) ? [to[i] doubleValue] : a;
		[out addObject:@(a + (b - a) * p)];
	}
	return out;
}

double TGLottieScalarAt(NSDictionary *prop, double frame, double defaultValue, NSMapTable *cursors) {
	NSArray *v = TGLottieValueAt(prop, frame, cursors);
	return v.count ? [v[0] doubleValue] : defaultValue;
}

void TGLottieGradientColourAt(NSArray *stops, NSInteger stopCount, CGFloat at, CGFloat *out) {
	CGFloat firstAt = [stops[0] doubleValue];
	if (at <= firstAt) {
		for (NSInteger c = 0; c < 3; c++)
			out[c] = [stops[1 + c] doubleValue];
		return;
	}
	for (NSInteger i = 1; i < stopCount; i++) {
		CGFloat here = [stops[i * 4] doubleValue];
		if (at > here)
			continue;
		CGFloat before = [stops[(i - 1) * 4] doubleValue];
		CGFloat span = here - before;
		CGFloat t = span > 0.0001 ? (at - before) / span : 0;
		for (NSInteger c = 0; c < 3; c++) {
			CGFloat from = [stops[(i - 1) * 4 + 1 + c] doubleValue];
			CGFloat to = [stops[i * 4 + 1 + c] doubleValue];
			out[c] = from + (to - from) * t;
		}
		return;
	}
	for (NSInteger c = 0; c < 3; c++)
		out[c] = [stops[(stopCount - 1) * 4 + 1 + c] doubleValue];
}

CGFloat TGLottieGradientAlphaAt(NSArray *stops, NSInteger stopCount, NSInteger transparencyStops, CGFloat at) {
	if (transparencyStops <= 0)
		return 1.0;

	NSInteger base = stopCount * 4;
	CGFloat firstAt = [stops[base] doubleValue];
	if (at <= firstAt)
		return [stops[base + 1] doubleValue];

	for (NSInteger i = 1; i < transparencyStops; i++) {
		CGFloat here = [stops[base + i * 2] doubleValue];
		if (at > here)
			continue;
		CGFloat before = [stops[base + (i - 1) * 2] doubleValue];
		CGFloat span = here - before;
		CGFloat t = span > 0.0001 ? (at - before) / span : 0;
		CGFloat from = [stops[base + (i - 1) * 2 + 1] doubleValue];
		CGFloat to = [stops[base + i * 2 + 1] doubleValue];
		return from + (to - from) * t;
	}
	return [stops[base + (transparencyStops - 1) * 2 + 1] doubleValue];
}

static dispatch_queue_t TGLottieParseQueue(void) {
	static dispatch_queue_t queue = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		queue = dispatch_queue_create("com.kern0x1b.telegram.lottie.parse", DISPATCH_QUEUE_SERIAL);
	});
	return queue;
}

static TGLottieAnimation *TGLottieParseFile(NSString *path) {
	NSData *raw = [NSData dataWithContentsOfFile:path];
	if (!raw.length)
		return nil;

	NSData *json = TGLottieGunzip(raw);
	if (!json.length)
		json = raw;

	NSError *err = nil;
	id parsed = [NSJSONSerialization JSONObjectWithData:json options:0 error:&err];
	if (![parsed isKindOfClass:NSDictionary.class]) {
		NSLog(@"TGLottie: bad JSON: %@", err);
		return nil;
	}
	NSDictionary *anim = parsed;

	NSArray *layers = anim[@"layers"];
	if (![layers isKindOfClass:NSArray.class])
		layers = nil;

	CGSize canvas = CGSizeMake([anim[@"w"] doubleValue], [anim[@"h"] doubleValue]);
	if (layers.count == 0 || canvas.width <= 0 || canvas.height <= 0)
		return nil;

	NSMutableDictionary *byIndex = [NSMutableDictionary dictionary];
	for (NSDictionary *layer in layers) {
		if (![layer isKindOfClass:NSDictionary.class])
			continue;
		id ind = layer[@"ind"];
		if ([ind isKindOfClass:NSNumber.class])
			byIndex[ind] = layer;
	}

	double ip = [anim[@"ip"] doubleValue];
	double op = [anim[@"op"] doubleValue];
	double fr = [anim[@"fr"] doubleValue];

	TGLottieAnimation *animation = [[TGLottieAnimation alloc] init];
	animation.reversedLayers = [[layers reverseObjectEnumerator] allObjects];
	animation.layersByIndex = byIndex;
	animation.inPoint = ip;
	animation.outPoint = (op > ip) ? op : (ip + 1.0);
	animation.frameRate = (fr > 0.0) ? fr : 60.0;
	animation.canvas = canvas;
	return animation;
}

@implementation TGLottieAnimation

+ (void)loadFileAtPath:(NSString *)path completion:(void (^)(TGLottieAnimation *animation))completion {
	dispatch_async(TGLottieParseQueue(), ^{
		TGLottieAnimation *animation = TGLottieParseFile(path);
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion)
				completion(animation);
		});
	});
}

@end
