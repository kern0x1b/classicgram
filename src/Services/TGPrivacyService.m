#import "TDLib.h"
#import "TGPrivacyService.h"

@implementation TGPrivacyService

+ (void)setDefaultAutoDeleteTime:(NSInteger)seconds completion:(void (^)(TDError *error))completion {
	TDMessageAutoDeleteTime *autoDelete = [[TDMessageAutoDeleteTime alloc] initWithTime:(int32_t)(seconds < 0 ? 0 : seconds)];
	[self setDefaultMessageAutoDeleteTime:autoDelete completion:^(__unused TDOk *ok, TDError *error) {
		completion(error);
	}];
}

@end
