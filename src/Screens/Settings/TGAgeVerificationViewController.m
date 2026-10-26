#import "TGAgeVerificationViewController.h"
#import "TGAgeVerificationDataSource.h"
#import "TGAgeVerificationScreen.h"

@interface TGAgeVerificationViewController ()
@property (nonatomic, strong) TGAgeVerificationDataSource *source;
@end

@implementation TGAgeVerificationViewController

- (instancetype)init {
	TGAgeVerificationDataSource *source = [[TGAgeVerificationDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGAgeVerificationScreenBuild(source); } style:TGAgeVerificationScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

@end
