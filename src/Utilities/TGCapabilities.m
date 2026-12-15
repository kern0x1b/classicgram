#import "TGCapabilities.h"
#import <UIKit/UIKit.h>

@interface TGCapabilities ()
+ (BOOL)is64Bit;
@end

@implementation TGCapabilities

+ (double)systemVersion {
	static double version = 0;
	if (version == 0)
		version = [[UIDevice currentDevice].systemVersion doubleValue];
	return version;
}

+ (BOOL)is64Bit {
	return sizeof(void *) == 8;
}

+ (NSUInteger)memoryMB {
	return (NSUInteger)([NSProcessInfo processInfo].physicalMemory / (1024 * 1024));
}

+ (BOOL)canRunWebApps {
	return [self systemVersion] >= 9.0 && NSClassFromString(@"WKWebView") != nil;
}

+ (BOOL)canPlayAnimatedStickers {
	return [TGDevice tier] >= TGDeviceTierLegacy;
}

+ (BOOL)canShowWallpaper {
	return [TGDevice tier] >= TGDeviceTierLegacy;
}

+ (BOOL)canAnimateInline {
	return [TGDevice tier] >= TGDeviceTierModern && [self is64Bit];
}

+ (BOOL)canHoldMultipleAccounts {
	return [TGDevice tier] >= TGDeviceTierFull;
}

@end
