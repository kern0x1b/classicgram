#import "TGAccountInfoService.h"
#import "TGClient+Premium.h"

@implementation TGAccountInfoService

+ (BOOL)isPremiumAccount {
	return [[TGClient shared] isPremiumAccount];
}

@end
