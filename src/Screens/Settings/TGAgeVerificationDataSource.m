#import "TGAgeVerificationDataSource.h"
#import "TGAgeVerificationContent.h"

@implementation TGAgeVerificationDataSource

- (TGAgeVerificationContent *)content {
	TGAgeVerificationContent *content = [[TGAgeVerificationContent alloc] init];
	content.minAge = self.minAge;
	content.hasBotUsername = self.botUsername.length > 0;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (void)verifyPressed {
	if (!self.botUsername.length || !self.onVerify)
		return;
	self.onVerify(self.botUsername);
}

@end
