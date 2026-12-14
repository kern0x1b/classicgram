#import "TGDeviceCapabilities.h"
#import "TGCall.h"
#import "TGCapabilities.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGCapability
@end

@implementation TGDeviceCapabilities

+ (NSArray *)all {
	NSString *everyDevice = TGStr_Device_RequirementEveryDevice();
	NSString *legacy512 = TGStr_Device_RequirementLegacy512();
	NSArray *rows = @[
		@[ TGStr_Device_CapabilityMessages(), @YES, everyDevice ],
		@[ TGStr_Device_CapabilityStickers(), @YES, everyDevice ],
		@[ TGStr_Device_CapabilityVoiceNotes(), @YES, everyDevice ],
		@[ TGStr_Device_CapabilityWallpaper(), @([TGCapabilities canShowWallpaper]), legacy512 ],
		@[ TGStr_Device_CapabilityAnimatedStickers(), @([TGCapabilities canPlayAnimatedStickers]), legacy512 ],
		@[ TGStr_Device_CapabilityCustomEmoji(), @([TGCapabilities canAnimateInline]), TGStr_Device_RequirementModern64() ],
		@[ TGStr_Device_CapabilityMiniApps(), @([TGCapabilities canRunWebApps]), TGStr_Device_RequirementIOS9() ],
		@[ TGStr_Device_CapabilityMultipleAccounts(), @([TGCapabilities canHoldMultipleAccounts]), TGStr_Device_RequirementFull2GB() ],
		@[ TGStr_Device_CapabilityVideoCalls(), @([TGCall canSendVideo]), TGStr_Device_RequirementVideoCalls() ],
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
