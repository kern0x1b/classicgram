#import "TGWebLinkDerivation.h"
#import "TDLib.h"

BOOL TGWebLinkTypeSupported(TDInternalLinkType *type) {
	switch (type.kind) {
		case TDInternalLinkTypeKindInternalLinkTypeWebApp:
		case TDInternalLinkTypeKindInternalLinkTypeMainWebApp:
		case TDInternalLinkTypeKindInternalLinkTypeAttachmentMenuBot:
		case TDInternalLinkTypeKindInternalLinkTypePassportDataRequest:
		case TDInternalLinkTypeKindInternalLinkTypePremiumFeaturesPage:
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftPurchase:
		case TDInternalLinkTypeKindInternalLinkTypeStarPurchase:
		case TDInternalLinkTypeKindInternalLinkTypeRestorePurchases:
		case TDInternalLinkTypeKindInternalLinkTypeGiftAuction:
		case TDInternalLinkTypeKindInternalLinkTypeGiftCollection:
		case TDInternalLinkTypeKindInternalLinkTypeChatFolderInvite:
		case TDInternalLinkTypeKindInternalLinkTypeRequestManagedBot:
		case TDInternalLinkTypeKindInternalLinkTypeTextCompositionStyle:
		case TDInternalLinkTypeKindInternalLinkTypeNewStory:
		case TDInternalLinkTypeKindInternalLinkTypeStoryAlbum:
		case TDInternalLinkTypeKindInternalLinkTypeLiveStory:
		case TDInternalLinkTypeKindInternalLinkTypeBusinessChat:
		case TDInternalLinkTypeKindInternalLinkTypeChatSelection:
			return NO;
		case TDInternalLinkTypeKindInternalLinkTypeAuthenticationCode:
		case TDInternalLinkTypeKindInternalLinkTypeBackground:
		case TDInternalLinkTypeKindInternalLinkTypeBotAddToChannel:
		case TDInternalLinkTypeKindInternalLinkTypeBotStart:
		case TDInternalLinkTypeKindInternalLinkTypeBotStartInGroup:
		case TDInternalLinkTypeKindInternalLinkTypeCallsPage:
		case TDInternalLinkTypeKindInternalLinkTypeChatAffiliateProgram:
		case TDInternalLinkTypeKindInternalLinkTypeChatBoost:
		case TDInternalLinkTypeKindInternalLinkTypeChatInvite:
		case TDInternalLinkTypeKindInternalLinkTypeContactsPage:
		case TDInternalLinkTypeKindInternalLinkTypeDirectMessagesChat:
		case TDInternalLinkTypeKindInternalLinkTypeGame:
		case TDInternalLinkTypeKindInternalLinkTypeGroupCall:
		case TDInternalLinkTypeKindInternalLinkTypeInstantView:
		case TDInternalLinkTypeKindInternalLinkTypeInvoice:
		case TDInternalLinkTypeKindInternalLinkTypeLanguagePack:
		case TDInternalLinkTypeKindInternalLinkTypeMessage:
		case TDInternalLinkTypeKindInternalLinkTypeMessageDraft:
		case TDInternalLinkTypeKindInternalLinkTypeMyProfilePage:
		case TDInternalLinkTypeKindInternalLinkTypeNewChannelChat:
		case TDInternalLinkTypeKindInternalLinkTypeNewGroupChat:
		case TDInternalLinkTypeKindInternalLinkTypeNewPrivateChat:
		case TDInternalLinkTypeKindInternalLinkTypeOauth:
		case TDInternalLinkTypeKindInternalLinkTypePhoneNumberConfirmation:
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftCode:
		case TDInternalLinkTypeKindInternalLinkTypeProxy:
		case TDInternalLinkTypeKindInternalLinkTypePublicChat:
		case TDInternalLinkTypeKindInternalLinkTypeQrCodeAuthentication:
		case TDInternalLinkTypeKindInternalLinkTypeSavedMessages:
		case TDInternalLinkTypeKindInternalLinkTypeSearch:
		case TDInternalLinkTypeKindInternalLinkTypeSettings:
		case TDInternalLinkTypeKindInternalLinkTypeStickerSet:
		case TDInternalLinkTypeKindInternalLinkTypeStory:
		case TDInternalLinkTypeKindInternalLinkTypeTheme:
		case TDInternalLinkTypeKindInternalLinkTypeUnknownDeepLink:
		case TDInternalLinkTypeKindInternalLinkTypeUpgradedGift:
		case TDInternalLinkTypeKindInternalLinkTypeUserPhoneNumber:
		case TDInternalLinkTypeKindInternalLinkTypeUserToken:
		case TDInternalLinkTypeKindInternalLinkTypeVideoChat:
		case TDInternalLinkTypeKindUnknown:
			return YES;
	}
}

NSString *TGWebLinkDeepLinkText(TDDeepLinkInfo *info) {
	NSString *text = info.text.text;
	if (text.length)
		return text;
	return nil;
}
