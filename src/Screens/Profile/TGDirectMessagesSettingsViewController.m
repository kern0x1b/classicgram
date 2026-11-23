#import "TGDirectMessagesSettingsViewController.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGPremiumService.h"

@implementation TGDirectMessagesSettingsViewController

- (instancetype)init {
	TGDirectMessagesSettingsDataSource *source = [[TGDirectMessagesSettingsDataSource alloc] init];
	self = [super initWithBridge:source];
	if (!self)
		return nil;
	_source = source;
	__weak typeof(self) weakSelf = self;
	source.screenChanged = ^{
		[weakSelf refreshScreen];
	};
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadCommission];
}

- (void)loadCommission {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService optionWithName:@"paid_message_earnings_per_mille" completion:^(TDOptionValue *value, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		NSNumber *earnings = error ? nil : TGNetworkOptionNumber(value);
		if (!strongSelf || !earnings)
			return;
		NSInteger percent = [earnings integerValue] / 10;
		if (percent <= 0)
			return;
		strongSelf.source.commissionPercent = percent;
		[strongSelf refreshScreen];
	}];
}

@end
