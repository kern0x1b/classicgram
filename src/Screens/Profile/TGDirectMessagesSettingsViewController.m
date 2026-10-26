#import "TGDirectMessagesSettingsViewController.h"
#import "TGDirectMessagesSettingsDataSource.h"
#import "TGDirectMessagesSettingsScreen.h"

@interface TGDirectMessagesSettingsViewController ()
@property (nonatomic, strong) TGDirectMessagesSettingsDataSource *source;
@end

@implementation TGDirectMessagesSettingsViewController

- (instancetype)init {
	TGDirectMessagesSettingsDataSource *source = [[TGDirectMessagesSettingsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGDirectMessagesSettingsScreenBuild(source); } style:TGDirectMessagesSettingsScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source loadCommission];
}

@end
