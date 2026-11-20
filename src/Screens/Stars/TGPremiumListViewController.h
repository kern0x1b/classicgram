#import <UIKit/UIKit.h>
#import "TGPremiumListController.h"

enum {
	TGPremiumListGiftCodes = 0,
	TGPremiumListGiveaways,
	TGPremiumListBoostLevels,
	TGPremiumListBoosters,
	TGPremiumListBusiness
};

@interface TGPremiumListViewController : TGPremiumListController

- (id)initWithMode:(NSInteger)mode chatId:(int64_t)chatId title:(NSString *)title;

@end
