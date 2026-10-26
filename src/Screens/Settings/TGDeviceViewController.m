#import "TGDeviceViewController.h"
#import "TGDeviceDataSource.h"
#import "TGDeviceScreen.h"

@interface TGDeviceViewController ()
@property (nonatomic, strong) TGDeviceDataSource *source;
@end

@implementation TGDeviceViewController

- (instancetype)init {
	TGDeviceDataSource *source = [[TGDeviceDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGDeviceScreenBuild(source); } style:TGDeviceScreenStyle()];
	if (self)
		self.source = source;
	return self;
}

@end
