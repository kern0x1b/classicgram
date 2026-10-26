#import "TGBotVerificationViewController.h"
#import "TGBotVerificationDataSource.h"
#import "TGBotVerificationScreen.h"

@implementation TGBotVerificationViewController

- (instancetype)init {
	TGBotVerificationDataSource *source = [[TGBotVerificationDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGBotVerificationScreenBuild(source); } style:TGBotVerificationScreenStyle()];
	if (self)
		source.controller = self;
	return self;
}

@end
