#import "TGTableScreenController.h"

typedef NS_ENUM(NSInteger, TGStickersPage) {
	TGStickersPageRoot = 0,
	TGStickersPageTrending = 1,
	TGStickersPageArchived = 2,
	TGStickersPageFavourites = 3,
	TGStickersPageSet = 4
};

@interface TGStickersViewController : TGTableScreenController

@property (nonatomic, assign, readonly) TGStickersPage page;

@property (nonatomic, assign) int64_t setId;

@property (nonatomic, strong) NSDictionary *set;

- (instancetype)initWithPage:(TGStickersPage)page;
- (instancetype)init NS_UNAVAILABLE;

@end
