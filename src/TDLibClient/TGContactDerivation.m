#import "TGContactDerivation.h"
#import "TDAcceptedGiftTypes.h"
#import "TDBlockList.h"

NSString *TGContactUsernameStatus(TDCheckChatUsernameResultKind kind) {
	switch (kind) {
		case TDCheckChatUsernameResultKindCheckChatUsernameResultOk:
			return @"ok";
		case TDCheckChatUsernameResultKindCheckChatUsernameResultUsernameInvalid:
			return @"invalid";
		case TDCheckChatUsernameResultKindCheckChatUsernameResultUsernameOccupied:
			return @"occupied";
		case TDCheckChatUsernameResultKindCheckChatUsernameResultUsernamePurchasable:
			return @"purchasable";
		case TDCheckChatUsernameResultKindCheckChatUsernameResultPublicChatsTooMany:
			return @"too_many";
		case TDCheckChatUsernameResultKindCheckChatUsernameResultPublicGroupsUnavailable:
			return @"unavailable";
		case TDCheckChatUsernameResultKindUnknown:
			return nil;
	}
	return nil;
}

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
