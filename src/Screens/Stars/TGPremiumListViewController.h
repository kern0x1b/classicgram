#import <UIKit/UIKit.h>
#import "TGPremiumListScreenController.h"

enum {
	TGPremiumListGiftCodes = 0,
	TGPremiumListGiveaways,
	TGPremiumListBoostLevels,
	TGPremiumListBoosters,
	TGPremiumListBusiness
};

@interface TGPremiumListViewController : TGPremiumListScreenController

- (id)initWithMode:(NSInteger)mode chatId:(int64_t)chatId title:(NSString *)title;

@end
