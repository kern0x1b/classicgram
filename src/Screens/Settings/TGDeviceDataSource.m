#import <UIKit/UIKit.h>
#import "TGDeviceDataSource.h"
#import "TGCapabilities.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@implementation TGDeviceDataSource

- (NSString *)modelName {
	return [TGDevice modelName] ?: TGStr_Device_UnknownModel();
}

- (NSString *)machine {
	return [TGDevice machine] ?: @"?";
}

- (NSString *)chipAndMemory {
	return [NSString stringWithFormat:@"%@, %lu MB",
		[TGDevice chip] ?: @"?", (unsigned long)[TGDevice memoryMB]];
}

- (NSString *)screenText {
	CGRect bounds = [UIScreen mainScreen].bounds;
	CGFloat scale = 1;
	if ([[UIScreen mainScreen] respondsToSelector:@selector(scale)])
		scale = [UIScreen mainScreen].scale;
	return [NSString stringWithFormat:@"%.0f x %.0f @%.0fx",
		bounds.size.width * scale, bounds.size.height * scale, scale];
}

- (NSString *)systemVersion {
	return [UIDevice currentDevice].systemVersion ?: @"?";
}

- (NSString *)freeSpaceText {
	NSString *path = NSHomeDirectory();
	if (!path)
		return @"?";
	NSError *error = nil;
	NSDictionary *attributes = [[NSFileManager defaultManager]
		attributesOfFileSystemForPath:path
								error:&error];
	NSNumber *free = attributes[NSFileSystemFreeSize];
	if (!free)
		return @"?";
	double megabytes = [free doubleValue] / (1024.0 * 1024.0);
	if (megabytes >= 1024.0)
		return [NSString stringWithFormat:@"%.1f GB", megabytes / 1024.0];
	return [NSString stringWithFormat:@"%.0f MB", megabytes];
}

- (NSString *)tierName {
	return [TGDevice tierName] ?: @"?";
}

- (NSArray *)capabilityRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (TGCapability *capability in [TGCapabilities all] ?: @[]) {
		NSString *identifier = [NSString stringWithFormat:@"capability.%ld", (long)index];
		NSString *detail = capability.available
			? TGStr_Device_CapabilityOn()
			: (capability.requirement ?: TGStr_Device_CapabilityOff());
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier
													   title:capability.name ?: @""
													  detail:detail
													copyable:NO];
		row.tone = capability.available ? TGTableRowTonePrimary : TGTableRowToneMuted;
		[rows addObject:row];
		index++;
	}
	return rows;
}

- (NSString *)featuresFooter {
	if ([TGCapabilities all].count == 0)
		return TGStr_Device_NoFeaturesFooter();
	return TGStr_Device_FeaturesFooter();
}

@end
