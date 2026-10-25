#import "TGPrivacyViewController.h"
#import "TGPasscodeDataSource.h"
#import "TGPasscodeScreen.h"

@interface TGPasscodeViewController ()
@property (nonatomic, strong) TGPasscodeDataSource *source;
@end

@implementation TGPasscodeViewController

- (instancetype)init {
	TGPasscodeDataSource *source = [[TGPasscodeDataSource alloc] init];
	self = [super initWithScreen:TGPasscodeScreenBuild(source)];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reloadWithScreen:TGPasscodeScreenBuild(self.source)];
}

@end
