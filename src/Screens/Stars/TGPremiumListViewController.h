#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

enum {
	TGPremiumListGiftCodes = 0,
	TGPremiumListGiveaways,
	TGPremiumListBoostLevels,
	TGPremiumListBoosters,
	TGPremiumListBusiness
};

@interface TGPremiumListViewController : TGTableScreenController

- (id)initWithMode:(NSInteger)mode chatId:(int64_t)chatId title:(NSString *)title;

@end
