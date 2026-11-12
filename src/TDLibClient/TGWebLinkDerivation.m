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
		default:
			return YES;
	}
}

NSString *TGWebLinkDeepLinkText(TDDeepLinkInfo *info) {
	NSString *text = info.text.text;
	if (text.length)
		return text;
	return nil;
}

BOOL TGWebLinkDeepLinkNeedsUpdate(TDDeepLinkInfo *info) {
	return info.needUpdateApplication;
}
