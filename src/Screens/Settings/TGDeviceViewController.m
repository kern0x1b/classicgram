#import "TGDeviceViewController.h"
#import "TGDeviceListBridge.h"
#import "TGDeviceModels.h"
#import "TGDeviceFields.h"
#import "TGCapabilities.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"

@interface TGDeviceViewController () <TGDeviceListHandler>

@property (nonatomic, strong) TGDeviceListBridge *listBridge;

@end

@implementation TGDeviceViewController

- (instancetype)init {
	TGDeviceListBridge *listBridge = [[TGDeviceListBridge alloc] init];
	self = [super initWithBridge:listBridge];
	if (!self)
		return nil;
	_listBridge = listBridge;
	listBridge.handler = self;
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGDeviceModels *container, NSError *error))completion {
	NSMutableArray *models = [NSMutableArray array];
	NSInteger index = 0;
	for (TGCapability *capability in [TGCapabilities all]) {
		NSString *identifier = [NSString stringWithFormat:@"capability.%ld", (long)index];
		NSString *detail = capability.available
			? TGStr_Device_CapabilityOn()
			: capability.requirement;
		[models addObject:@{
			@"identifier": identifier,
			@"title": capability.name,
			@"detail": detail,
		}];
		index++;
	}
	TGDeviceModels *container = [[TGDeviceModels alloc] init];
	container.models = models;
	completion(container, nil);
}

- (NSString *)modelName {
	return [TGDevice modelName];
}

- (NSString *)machine {
	return [TGDevice machine];
}

- (NSString *)chipAndMemory {
	NSString *memory = [NSString stringWithFormat:@"%lu MB", (unsigned long)[TGDevice memoryMB]];
	NSString *chip = [TGDevice chip];
	return chip ? [NSString stringWithFormat:@"%@, %@", chip, memory] : memory;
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
	return [UIDevice currentDevice].systemVersion;
}

- (NSString *)freeSpaceText {
	NSString *path = NSHomeDirectory();
	if (!path)
		return nil;
	NSError *error = nil;
	NSDictionary *attributes = [[NSFileManager defaultManager]
		attributesOfFileSystemForPath:path
							error:&error];
	NSNumber *free = attributes[NSFileSystemFreeSize];
	if (!free)
		return nil;
	double megabytes = [free doubleValue] / (1024.0 * 1024.0);
	if (megabytes >= 1024.0)
		return [NSString stringWithFormat:@"%.1f GB", megabytes / 1024.0];
	return [NSString stringWithFormat:@"%.0f MB", megabytes];
}

- (NSString *)tierName {
	return [TGDevice tierName];
}

- (NSString *)featuresFooter {
	if ([TGCapabilities all].count == 0)
		return TGStr_Device_NoFeaturesFooter();
	return TGStr_Device_FeaturesFooter();
}

@end