#import "TGBusinessDerivation.h"
#import "TGFlattenValues.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"

TDBusinessRecipients *TGBusinessRecipientsInput(NSDictionary *recipients) {
	if (!recipients)
		return nil;
	return [[TDBusinessRecipients alloc] initWithChatIds:recipients[@"chatIds"]
										excludedChatIds:recipients[@"excludedChatIds"]
									  selectExistingChats:TGFlattenBool(recipients[@"existingChats"])
										selectNewChats:TGFlattenBool(recipients[@"newChats"])
										selectContacts:TGFlattenBool(recipients[@"contacts"])
									 selectNonContacts:TGFlattenBool(recipients[@"nonContacts"])
										excludeSelected:TGFlattenBool(recipients[@"excludeSelected"])];
}

TDBusinessBotRights *TGBusinessRightsInput(NSDictionary *rights) {
	if (!rights)
		return nil;
	return [[TDBusinessBotRights alloc] initWithCanReply:TGFlattenBool(rights[@"canReply"])
										 canReadMessages:TGFlattenBool(rights[@"canReadMessages"])
								   canDeleteSentMessages:TGFlattenBool(rights[@"canDeleteSentMessages"])
									canDeleteAllMessages:TGFlattenBool(rights[@"canDeleteAllMessages"])
											 canEditName:TGFlattenBool(rights[@"canEditName"])
											  canEditBio:TGFlattenBool(rights[@"canEditBio"])
									 canEditProfilePhoto:TGFlattenBool(rights[@"canEditProfilePhoto"])
										 canEditUsername:TGFlattenBool(rights[@"canEditUsername"])
									canViewGiftsAndStars:TGFlattenBool(rights[@"canViewGiftsAndStars"])
											canSellGifts:TGFlattenBool(rights[@"canSellGifts"])
								   canChangeGiftSettings:TGFlattenBool(rights[@"canChangeGiftSettings"])
							 canTransferAndUpgradeGifts:TGFlattenBool(rights[@"canTransferAndUpgradeGifts"])
									   canTransferStars:TGFlattenBool(rights[@"canTransferStars"])
									   canManageStories:TGFlattenBool(rights[@"canManageStories"])];
}

TDInputFile *TGBusinessStartPageStickerInput(TDSticker *sticker) {
	long long pickedFileId = TGStickerFileId(sticker);
	if (pickedFileId != 0)
		return [[TDInputFileId alloc] initWithIdentifier:(int32_t)pickedFileId];
	NSString *remoteId = sticker.sticker.remote.identifier;
	if (!remoteId.length)
		return nil;
	return [[TDInputFileRemote alloc] initWithIdentifier:remoteId];
}

TDInputBusinessStartPage *TGBusinessStartPageInput(NSString *title, NSString *message, TDSticker *sticker) {
	if (!title.length && !message.length)
		return nil;
	return [[TDInputBusinessStartPage alloc] initWithTitle:title
												   message:message
												   sticker:TGBusinessStartPageStickerInput(sticker)];
}

TDBusinessLocation *TGBusinessLocationInput(NSString *address, double latitude, double longitude, BOOL hasPoint) {
	if (!address.length)
		return nil;
	TDLocation *point = hasPoint ? [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:0] : nil;
	return [[TDBusinessLocation alloc] initWithLocation:point address:address];
}

TDBusinessConnectedBot *TGBusinessConnectedBotInput(int64_t botUserId, NSDictionary *recipients, NSDictionary *rights) {
	return [[TDBusinessConnectedBot alloc] initWithBotUserId:botUserId
												  recipients:TGBusinessRecipientsInput(recipients)
													  rights:TGBusinessRightsInput(rights)];
}
