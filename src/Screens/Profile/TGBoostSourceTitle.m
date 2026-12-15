#import "TGBoostSourceTitle.h"
#import "TGStrings.h"

NSString *TGBoostSourceTitle(TGBoostSourceKind kind) {
	switch (kind) {
		case TGBoostSourceGiveaway:
			return TGStr_Message_Giveaway();
		case TGBoostSourcePremium:
			return TGStr_Premium_Title();
		case TGBoostSourceGiftCode:
			return TGStr_GiftLink_Title();
	}
}
