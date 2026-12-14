#import "TGBotStartLink.h"
#import "TDLib.h"

@interface TGBotStartLink ()

@property (nonatomic, assign) TGBotStartLinkKind kind;
@property (nonatomic, copy, nullable) NSString *username;
@property (nonatomic, copy, nullable) NSString *parameter;
@property (nonatomic, assign) BOOL autostart;
@property (nonatomic, strong, nullable) TDChatAdministratorRights *administratorRights;

@end

@implementation TGBotStartLink

+ (nullable instancetype)linkForType:(nullable TDInternalLinkType *)type {
	if (!type)
		return nil;
	switch (type.kind) {
		case TDInternalLinkTypeKindInternalLinkTypeBotStart: {
			TDInternalLinkTypeBotStart *start = (TDInternalLinkTypeBotStart *)type;
			TGBotStartLink *link = [[self alloc] init];
			link.kind = TGBotStartLinkKindPrivate;
			link.username = start.botUsername;
			link.parameter = start.startParameter;
			link.autostart = start.autostart;
			return link;
		}
		case TDInternalLinkTypeKindInternalLinkTypeBotStartInGroup: {
			TDInternalLinkTypeBotStartInGroup *group = (TDInternalLinkTypeBotStartInGroup *)type;
			TGBotStartLink *link = [[self alloc] init];
			link.kind = TGBotStartLinkKindGroup;
			link.username = group.botUsername;
			link.parameter = group.startParameter;
			link.administratorRights = group.administratorRights;
			return link;
		}
		case TDInternalLinkTypeKindInternalLinkTypeBotAddToChannel: {
			TDInternalLinkTypeBotAddToChannel *channel = (TDInternalLinkTypeBotAddToChannel *)type;
			TGBotStartLink *link = [[self alloc] init];
			link.kind = TGBotStartLinkKindChannel;
			link.username = channel.botUsername;
			link.administratorRights = channel.administratorRights;
			return link;
		}
		case TDInternalLinkTypeKindInternalLinkTypeAttachmentMenuBot:
		case TDInternalLinkTypeKindInternalLinkTypeAuthenticationCode:
		case TDInternalLinkTypeKindInternalLinkTypeBackground:
		case TDInternalLinkTypeKindInternalLinkTypeBusinessChat:
		case TDInternalLinkTypeKindInternalLinkTypeCallsPage:
		case TDInternalLinkTypeKindInternalLinkTypeChatAffiliateProgram:
		case TDInternalLinkTypeKindInternalLinkTypeChatBoost:
		case TDInternalLinkTypeKindInternalLinkTypeChatFolderInvite:
		case TDInternalLinkTypeKindInternalLinkTypeChatInvite:
		case TDInternalLinkTypeKindInternalLinkTypeChatSelection:
		case TDInternalLinkTypeKindInternalLinkTypeContactsPage:
		case TDInternalLinkTypeKindInternalLinkTypeDirectMessagesChat:
		case TDInternalLinkTypeKindInternalLinkTypeGame:
		case TDInternalLinkTypeKindInternalLinkTypeGiftAuction:
		case TDInternalLinkTypeKindInternalLinkTypeGiftCollection:
		case TDInternalLinkTypeKindInternalLinkTypeGroupCall:
		case TDInternalLinkTypeKindInternalLinkTypeInstantView:
		case TDInternalLinkTypeKindInternalLinkTypeInvoice:
		case TDInternalLinkTypeKindInternalLinkTypeLanguagePack:
		case TDInternalLinkTypeKindInternalLinkTypeLiveStory:
		case TDInternalLinkTypeKindInternalLinkTypeMainWebApp:
		case TDInternalLinkTypeKindInternalLinkTypeMessage:
		case TDInternalLinkTypeKindInternalLinkTypeMessageDraft:
		case TDInternalLinkTypeKindInternalLinkTypeMyProfilePage:
		case TDInternalLinkTypeKindInternalLinkTypeNewChannelChat:
		case TDInternalLinkTypeKindInternalLinkTypeNewGroupChat:
		case TDInternalLinkTypeKindInternalLinkTypeNewPrivateChat:
		case TDInternalLinkTypeKindInternalLinkTypeNewStory:
		case TDInternalLinkTypeKindInternalLinkTypeOauth:
		case TDInternalLinkTypeKindInternalLinkTypePassportDataRequest:
		case TDInternalLinkTypeKindInternalLinkTypePhoneNumberConfirmation:
		case TDInternalLinkTypeKindInternalLinkTypePremiumFeaturesPage:
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftCode:
		case TDInternalLinkTypeKindInternalLinkTypePremiumGiftPurchase:
		case TDInternalLinkTypeKindInternalLinkTypeProxy:
		case TDInternalLinkTypeKindInternalLinkTypePublicChat:
		case TDInternalLinkTypeKindInternalLinkTypeQrCodeAuthentication:
		case TDInternalLinkTypeKindInternalLinkTypeRequestManagedBot:
		case TDInternalLinkTypeKindInternalLinkTypeRestorePurchases:
		case TDInternalLinkTypeKindInternalLinkTypeSavedMessages:
		case TDInternalLinkTypeKindInternalLinkTypeSearch:
		case TDInternalLinkTypeKindInternalLinkTypeSettings:
		case TDInternalLinkTypeKindInternalLinkTypeStarPurchase:
		case TDInternalLinkTypeKindInternalLinkTypeStickerSet:
		case TDInternalLinkTypeKindInternalLinkTypeStory:
		case TDInternalLinkTypeKindInternalLinkTypeStoryAlbum:
		case TDInternalLinkTypeKindInternalLinkTypeTextCompositionStyle:
		case TDInternalLinkTypeKindInternalLinkTypeTheme:
		case TDInternalLinkTypeKindInternalLinkTypeUnknownDeepLink:
		case TDInternalLinkTypeKindInternalLinkTypeUpgradedGift:
		case TDInternalLinkTypeKindInternalLinkTypeUserPhoneNumber:
		case TDInternalLinkTypeKindInternalLinkTypeUserToken:
		case TDInternalLinkTypeKindInternalLinkTypeVideoChat:
		case TDInternalLinkTypeKindInternalLinkTypeWebApp:
		case TDInternalLinkTypeKindInternalLinkTypeBotInvite:
		case TDInternalLinkTypeKindInternalLinkTypeTonConnect:
		case TDInternalLinkTypeKindInternalLinkTypeTonWalletTransfer:
		case TDInternalLinkTypeKindUnknown:
			return nil;
	}
}

@end
