#import "TGContactDerivation.h"
#import "TDLib.h"

BOOL TGContactAcceptsGifts(TDAcceptedGiftTypes *types) {
	return types.unlimitedGifts || types.limitedGifts || types.upgradedGifts;
}

BOOL TGContactAcceptsPremiumGift(TDAcceptedGiftTypes *types) {
	return types.premiumSubscription;
}

BOOL TGContactIsBlocked(TDBlockList *blockList) {
	return blockList.kind == TDBlockListKindBlockListMain;
}

NSString *TGContactCanSendBlockReason(TDCanSendMessageToUserResultKind kind) {
	switch (kind) {
		case TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserIsDeleted:
			return @"deleted";
		case TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserRestrictsNewChats:
			return @"restricted";
		case TDCanSendMessageToUserResultKindCanSendMessageToUserResultOk:
		case TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserHasPaidMessages:
		case TDCanSendMessageToUserResultKindUnknown:
			return nil;
	}
	return nil;
}
