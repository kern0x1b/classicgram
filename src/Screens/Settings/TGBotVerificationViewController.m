#import "TGBotVerificationViewController.h"
#import "TGBotVerificationContent.h"
#import "TGBotVerificationDataSource.h"

@interface TGBotVerificationViewController () <TGBotVerificationBridge>

@property (nonatomic, strong) TGBotVerificationDataSource *source;

@end

@implementation TGBotVerificationViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.source = [[TGBotVerificationDataSource alloc] init];
	self.source.controller = self;
	self.bridge = self;
	return self;
}

- (TGBotVerificationContent *)content {
	return [self.source content];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)askForBotUsername {
	[self.source askForBotUsername];
}

- (void)askForGrantTarget {
	[self.source askForGrantTarget];
}

- (void)askForRevokeTarget {
	[self.source askForRevokeTarget];
}

@end
