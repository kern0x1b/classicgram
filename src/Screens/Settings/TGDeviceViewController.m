#import "TGDeviceViewController.h"
#import "TGDeviceDataSource.h"
#import "TGDeviceScreen.h"

@interface TGDeviceViewController ()
@property (nonatomic, strong) TGDeviceDataSource *source;
@end

@implementation TGDeviceViewController

- (instancetype)init {
	TGDeviceDataSource *source = [[TGDeviceDataSource alloc] init];
	self = [super initWithScreen:TGDeviceScreenBuild(source)];
	if (self)
		self.source = source;
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reloadWithScreen:TGDeviceScreenBuild(self.source)];
}

@end
