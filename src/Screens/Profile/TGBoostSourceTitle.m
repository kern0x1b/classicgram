#import "TGBoostSourceTitle.h"
#import "TGStrings.h"
#import "TDLib.h"

NSString *TGBoostSourceTitle(TDChatBoostSource *source) {
	switch (source.kind) {
		case TDChatBoostSourceKindChatBoostSourceGiveaway:
			return TGStr_Message_Giveaway();
		case TDChatBoostSourceKindChatBoostSourcePremium:
			return TGStr_Premium_Title();
		case TDChatBoostSourceKindChatBoostSourceGiftCode:
			return TGStr_GiftLink_Title();
		case TDChatBoostSourceKindUnknown:
			return nil;
	}
	return nil;
}
