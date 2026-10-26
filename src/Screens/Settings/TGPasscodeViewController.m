#import "TGPrivacyViewController.h"
#import "TGPasscodeDataSource.h"
#import "TGPasscodeScreen.h"

@interface TGPasscodeViewController ()
@property (nonatomic, strong) TGPasscodeDataSource *source;
@end

@implementation TGPasscodeViewController

- (instancetype)init {
	TGPasscodeDataSource *source = [[TGPasscodeDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGPasscodeScreenBuild(source); } style:TGPasscodeScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

@end
