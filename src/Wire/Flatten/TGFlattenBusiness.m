#import "TGFlattenBusiness.h"
#import "TGFlattenValues.h"

static NSDictionary *TGBizDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGBizArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : @[];
}

NSDictionary *TGBizRecipientsFrom(NSDictionary *recipients) {
	return @{
		@"existingChats" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"select_existing_chats"])),
		@"newChats" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"select_new_chats"])),
		@"contacts" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"select_contacts"])),
		@"nonContacts" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"select_non_contacts"])),
		@"chatIds" : TGBizArray(TGFlattenDictOf(recipients)[@"chat_ids"]),
		@"excludedChatIds" : TGBizArray(TGFlattenDictOf(recipients)[@"excluded_chat_ids"]),
		@"excludeSelected" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"exclude_selected"])),
	};
}

NSDictionary *TGBizRightsFrom(NSDictionary *rights) {
	return @{
		@"canReply" : @(TGFlattenBool(rights[@"can_reply"])),
		@"canReadMessages" : @(TGFlattenBool(rights[@"can_read_messages"])),
		@"canDeleteSentMessages" : @(TGFlattenBool(rights[@"can_delete_sent_messages"])),
		@"canDeleteAllMessages" : @(TGFlattenBool(rights[@"can_delete_all_messages"])),
		@"canEditName" : @(TGFlattenBool(rights[@"can_edit_name"])),
		@"canEditBio" : @(TGFlattenBool(rights[@"can_edit_bio"])),
		@"canEditProfilePhoto" : @(TGFlattenBool(rights[@"can_edit_profile_photo"])),
		@"canEditUsername" : @(TGFlattenBool(rights[@"can_edit_username"])),
		@"canViewGiftsAndStars" : @(TGFlattenBool(rights[@"can_view_gifts_and_stars"])),
		@"canSellGifts" : @(TGFlattenBool(rights[@"can_sell_gifts"])),
		@"canChangeGiftSettings" : @(TGFlattenBool(rights[@"can_change_gift_settings"])),
		@"canTransferAndUpgradeGifts" : @(TGFlattenBool(rights[@"can_transfer_and_upgrade_gifts"])),
		@"canTransferStars" : @(TGFlattenBool(rights[@"can_transfer_stars"])),
		@"canManageStories" : @(TGFlattenBool(rights[@"can_manage_stories"])),
	};
}

NSDictionary *TGBizFlattenLink(NSDictionary *link) {
	if (!TGBizDict(link))
		return nil;
	NSDictionary *text = TGBizDict(TGFlattenDictOf(link)[@"text"]);
	return @{
		@"link" : [TGFlattenDictOf(link)[@"link"] isKindOfClass:NSString.class] ? TGFlattenDictOf(link)[@"link"] : @"",
		@"title" : [TGFlattenDictOf(link)[@"title"] isKindOfClass:NSString.class] ? TGFlattenDictOf(link)[@"title"] : @"",
		@"text" : [TGFlattenDictOf(text)[@"text"] isKindOfClass:NSString.class] ? TGFlattenDictOf(text)[@"text"] : @"",
		@"entities" : TGBizArray(TGFlattenDictOf(text)[@"entities"]),
		@"viewCount" : TGFlattenDictOf(link)[@"view_count"] ?: @0,
	};
}
