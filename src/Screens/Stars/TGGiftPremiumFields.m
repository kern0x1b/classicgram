#import "TGGiftPremiumFields.h"
#import "TGStrings.h"
#import "TDLib.h"

NSString *TGGiftPremiumTitle(TDPremiumGiftPaymentOption *option) {
	return TGStr_Premium_Gift_Months(option.monthCount);
}

NSString *TGGiftPremiumDetail(TDPremiumGiftPaymentOption *option) {
	return TGStr_Premium_Gift_Stars((NSInteger)option.starCount);
}
