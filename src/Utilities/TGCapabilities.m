#import "TGCapabilities.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <UIKit/UIKit.h>

@implementation TGCapability
@end

static BOOL (^sVideoEncoderProbe)(void) = nil;

@interface TGCapabilities ()
+ (BOOL)is64Bit;
+ (BOOL)canRunWebApps;
+ (BOOL)canAnimateInline;
+ (BOOL)canHoldMultipleAccounts;
+ (BOOL)canEncodeVideoCall;
+ (BOOL)canPlayAnimatedStickers;
@end

@implementation TGCapabilities

+ (void)setVideoEncoderProbe:(BOOL (^)(void))probe {
	sVideoEncoderProbe = [probe copy];
}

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

+ (BOOL)canEncodeVideoCall {
	return sVideoEncoderProbe ? sVideoEncoderProbe() : NO;
}

+ (NSArray *)all {
	NSString *everyDevice = TGStr_Device_RequirementEveryDevice();
	NSString *legacy512 = TGStr_Device_RequirementLegacy512();
	NSArray *rows = @[
		@[ TGStr_Device_CapabilityMessages(), @YES, everyDevice ],
		@[ TGStr_Device_CapabilityStickers(), @YES, everyDevice ],
		@[ TGStr_Device_CapabilityVoiceNotes(), @YES, everyDevice ],
		@[ TGStr_Device_CapabilityWallpaper(), @([self canShowWallpaper]), legacy512 ],
		@[ TGStr_Device_CapabilityAnimatedStickers(), @([self canPlayAnimatedStickers]), legacy512 ],
		@[ TGStr_Device_CapabilityCustomEmoji(), @([self canAnimateInline]), TGStr_Device_RequirementModern64() ],
		@[ TGStr_Device_CapabilityMiniApps(), @([self canRunWebApps]), TGStr_Device_RequirementIOS9() ],
		@[ TGStr_Device_CapabilityMultipleAccounts(), @([self canHoldMultipleAccounts]), TGStr_Device_RequirementFull2GB() ],
		@[ TGStr_Device_CapabilityVideoCalls(), @([self canEncodeVideoCall]), TGStr_Device_RequirementVideoCalls() ],
	];

	NSMutableArray *out = [NSMutableArray array];
	for (NSArray *row in rows) {
		TGCapability *capability = [[TGCapability alloc] init];
		capability.name = row[0];
		capability.available = [row[1] boolValue];
		capability.requirement = row[2];
		[out addObject:capability];
	}
	return out;
}

@end
