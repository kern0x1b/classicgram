#import <Foundation/Foundation.h>

enum {
	TGPremiumRowPlain = 0,
	TGPremiumRowTappable,
	TGPremiumRowLevel,
	TGPremiumRowLoadMore
};

NSString *TGPremiumListTitle(id value);
NSString *TGPremiumListDetail(id value);
BOOL TGPremiumListIsPlain(id kind);
BOOL TGPremiumListIsTappable(id kind);
BOOL TGPremiumListIsLevel(id kind);
BOOL TGPremiumListIsLoadMore(id kind);
