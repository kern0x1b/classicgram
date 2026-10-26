#import "TGTimeZonePickerViewController.h"
#import "TGTimeZonePickerDataSource.h"
#import "TGTimeZonePickerScreen.h"

@interface TGTimeZonePickerViewController ()
@property (nonatomic, strong) TGTimeZonePickerDataSource *source;
@end

@implementation TGTimeZonePickerViewController {
	BOOL _picked;
}

- (instancetype)init {
	TGTimeZonePickerDataSource *source = [[TGTimeZonePickerDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGTimeZonePickerScreenBuild(source); } style:TGTimeZonePickerScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onPick = ^(NSString *timeZoneId) {
			[weakSelf pickTimeZone:timeZoneId];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[self syncSource];
	[super viewDidLoad];
}

- (void)syncSource {
	self.source.selectedTimeZoneId = self.selectedTimeZoneId;
}

- (void)pickTimeZone:(NSString *)timeZoneId {
	if (_picked)
		return;
	_picked = YES;
	void (^picked)(NSString *) = self.onPicked;
	[self.navigationController popViewControllerAnimated:YES];
	if (picked)
		picked(timeZoneId);
}

@end
