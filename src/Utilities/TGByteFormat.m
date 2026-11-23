#import "TGByteFormat.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <math.h>

static NSString *TGMediaFormatBytesCompute(long long bytes) {
	if (bytes < 1024)
		return TGStr_FileSize_B([NSString stringWithFormat:@"%lld", bytes]);

	double kb = bytes / 1024.0;
	double roundedKb = round(kb);
	if (roundedKb < 1024.0)
		return TGStr_FileSize_KB([NSString stringWithFormat:@"%.0f", roundedKb]);

	double mb = bytes / (1024.0 * 1024.0);
	double roundedMb = round(mb * 10.0) / 10.0;
	if (roundedMb < 1024.0)
		return TGStr_FileSize_MB([NSString stringWithFormat:@"%.1f", roundedMb]);

	double gb = bytes / (1024.0 * 1024.0 * 1024.0);
	return TGStr_FileSize_GB([NSString stringWithFormat:@"%.2f", gb]);
}

NSString *TGMediaFormatBytes(long long bytes) {
	static NSMutableDictionary<NSNumber *, NSString *> *cache;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSMutableDictionary alloc] init];
	});

	NSNumber *key = @(bytes);
	@synchronized (cache) {
		NSString *cached = cache[key];
		if (cached)
			return cached;
		NSString *result = TGMediaFormatBytesCompute(bytes);
		if (cache.count >= 512)
			[cache removeAllObjects];
		cache[key] = result;
		return result;
	}
}

NSString *TGUsageFormatBytes(long long bytes) {
	if (bytes <= 0)
		return TGStr_FileSize_KB(@"0");
	if (bytes < 1024)
		return TGStr_FileSize_KB(@"1");
	if (bytes < 1024 * 1024)
		return TGStr_FileSize_KB([NSString stringWithFormat:@"%lld", bytes / 1024]);
	if (bytes < 1024LL * 1024LL * 1024LL)
		return TGStr_FileSize_MB([NSString stringWithFormat:@"%.1f", bytes / (1024.0 * 1024.0)]);
	return TGStr_FileSize_GB([NSString stringWithFormat:@"%.2f", bytes / (1024.0 * 1024.0 * 1024.0)]);
}
