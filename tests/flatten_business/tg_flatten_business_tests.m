#import "tg_flatten_business_tests.h"
#import "../../src/Wire/Flatten/TGFlattenBusiness.h"
#import "../../src/TDLibClient/TGBusinessDerivation.h"
#import "TDBusinessRecipients.h"
#import "TDBusinessBotRights.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenBusinessTestRightsRoundTripsFullSet(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *tdRights = @{
		@"can_reply" : @YES,
		@"can_read_messages" : @YES,
		@"can_delete_sent_messages" : @YES,
		@"can_delete_all_messages" : @YES,
		@"can_edit_name" : @YES,
		@"can_edit_bio" : @YES,
		@"can_edit_profile_photo" : @YES,
		@"can_edit_username" : @YES,
		@"can_view_gifts_and_stars" : @YES,
		@"can_sell_gifts" : @YES,
		@"can_change_gift_settings" : @YES,
		@"can_transfer_and_upgrade_gifts" : @YES,
		@"can_transfer_stars" : @YES,
		@"can_manage_stories" : @YES,
	};

	NSDictionary *flat = TGBizRightsFrom(tdRights);

	TGTestExpectTrue(&outcome, [flat[@"canReply"] boolValue] && [flat[@"canReadMessages"] boolValue] &&
			[flat[@"canDeleteSentMessages"] boolValue] && [flat[@"canDeleteAllMessages"] boolValue] &&
			[flat[@"canEditName"] boolValue] && [flat[@"canEditBio"] boolValue] &&
			[flat[@"canEditProfilePhoto"] boolValue] && [flat[@"canEditUsername"] boolValue] &&
			[flat[@"canViewGiftsAndStars"] boolValue] && [flat[@"canSellGifts"] boolValue] &&
			[flat[@"canChangeGiftSettings"] boolValue] && [flat[@"canTransferAndUpgradeGifts"] boolValue] &&
			[flat[@"canTransferStars"] boolValue] && [flat[@"canManageStories"] boolValue],
			"a full set of TDLib rights must flatten with every camelCase key true");

	TDBusinessBotRights *input = TGBusinessRightsInput(flat);

	TGTestExpectTrue(&outcome, input.canReply && input.canReadMessages &&
			input.canDeleteSentMessages && input.canDeleteAllMessages &&
			input.canEditName && input.canEditBio &&
			input.canEditProfilePhoto && input.canEditUsername &&
			input.canViewGiftsAndStars && input.canSellGifts &&
			input.canChangeGiftSettings && input.canTransferAndUpgradeGifts &&
			input.canTransferStars && input.canManageStories,
			"deriving rights from a full flattened set must keep every flag true");

	return outcome;
}

TGTestOutcome TGFlattenBusinessTestRightsRoundTripsPartialSet(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *tdRights = @{@"can_reply" : @YES};

	NSDictionary *flat = TGBizRightsFrom(tdRights);

	TGTestExpectTrue(&outcome, [flat[@"canReply"] boolValue],
			"a partial rights set must still flatten the one key that is present");
	TGTestExpectTrue(&outcome, ![flat[@"canReadMessages"] boolValue] && ![flat[@"canManageStories"] boolValue],
			"a partial rights set must default every missing key to false, not crash on the missing value");

	TDBusinessBotRights *input = TGBusinessRightsInput(flat);

	TGTestExpectTrue(&outcome, input.canReply,
			"deriving rights from a partial flattened set must preserve the one true flag");
	TGTestExpectTrue(&outcome, !input.canReadMessages && !input.canManageStories,
			"deriving rights from a partial flattened set must leave every other flag false");

	return outcome;
}

TGTestOutcome TGFlattenBusinessTestRecipientsRoundTripsBothDirections(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *tdRecipients = @{
		@"select_existing_chats" : @YES,
		@"select_new_chats" : @NO,
		@"select_contacts" : @YES,
		@"select_non_contacts" : @NO,
		@"chat_ids" : @[ @111, @222 ],
		@"excluded_chat_ids" : @[],
		@"exclude_selected" : @NO,
	};

	NSDictionary *flat = TGBizRecipientsFrom(tdRecipients);

	TGTestExpectTrue(&outcome, [flat[@"existingChats"] boolValue],
			"select_existing_chats must flatten to existingChats");
	TGTestExpectTrue(&outcome, ![flat[@"newChats"] boolValue],
			"select_new_chats must flatten to newChats");
	TGTestExpectTrue(&outcome, [flat[@"contacts"] boolValue],
			"select_contacts must flatten to contacts");
	TGTestExpectTrue(&outcome, ![flat[@"nonContacts"] boolValue],
			"select_non_contacts must flatten to nonContacts");
	TGTestExpectTrue(&outcome, [flat[@"chatIds"] isEqual:(@[ @111, @222 ])],
			"chat_ids must flatten to chatIds");
	TGTestExpectTrue(&outcome, ![flat[@"excludeSelected"] boolValue],
			"exclude_selected false must flatten to excludeSelected false");

	TDBusinessRecipients *input = TGBusinessRecipientsInput(flat);

	TGTestExpectTrue(&outcome, [input.chatIds isEqual:(@[ @111, @222 ])] && [input.excludedChatIds isEqual:@[]],
			"the derived recipients must carry the same chatIds and excludedChatIds arrays it was given");
	TGTestExpectTrue(&outcome, input.selectExistingChats && !input.selectNewChats && input.selectContacts &&
			!input.selectNonContacts,
			"deriving recipients from the flattened dictionary must keep every select flag");
	TGTestExpectTrue(&outcome, !input.excludeSelected,
			"the common only-these-chats case must derive excludeSelected as false, unchanged");

	return outcome;
}

TGTestOutcome TGFlattenBusinessTestRecipientsPreservesExcludeSelectedTrueOnRoundTrip(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *tdRecipients = @{
		@"select_existing_chats" : @YES,
		@"select_new_chats" : @YES,
		@"select_contacts" : @YES,
		@"select_non_contacts" : @YES,
		@"chat_ids" : @[ @111, @222 ],
		@"excluded_chat_ids" : @[],
		@"exclude_selected" : @YES,
	};

	NSDictionary *flat = TGBizRecipientsFrom(tdRecipients);

	TGTestExpectTrue(&outcome, [flat[@"excludeSelected"] boolValue],
			"a server-side exclude_selected:true (\"everyone except the selected chats\") must not be silently dropped on read");
	TGTestExpectTrue(&outcome, [flat[@"chatIds"] isEqual:(@[ @111, @222 ])],
			"the excluded chat ids themselves, carried in chat_ids when exclude_selected is true, must still round-trip");

	TDBusinessRecipients *input = TGBusinessRecipientsInput(flat);

	TGTestExpectTrue(&outcome, input.excludeSelected,
			"saving back an untouched exclude_selected:true configuration must not flip it to false and widen who receives the message");
	TGTestExpectTrue(&outcome, [input.chatIds isEqual:(@[ @111, @222 ])],
			"the two deliberately-excluded chat ids must still be the ones sent back, not dropped or moved");

	return outcome;
}

TGTestOutcome TGFlattenBusinessTestFlattenLinkComposesRealisticPayload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *link = @{
		@"link" : @"https://t.me/m/abc123",
		@"title" : @"My Link",
		@"text" : @{@"@type" : @"formattedText", @"text" : @"Hello there", @"entities" : @[]},
		@"view_count" : @42,
	};

	NSDictionary *flat = TGBizFlattenLink(link);

	TGTestExpectTrue(&outcome, [flat[@"link"] isEqualToString:@"https://t.me/m/abc123"],
			"a well-formed business chat link must round-trip its link string");
	TGTestExpectTrue(&outcome, [flat[@"title"] isEqualToString:@"My Link"],
			"a well-formed business chat link must round-trip its title");
	TGTestExpectTrue(&outcome, [flat[@"text"] isEqualToString:@"Hello there"],
			"a well-formed business chat link must pull its text out of the nested formattedText");
	TGTestExpectEqualInteger(&outcome, [flat[@"viewCount"] integerValue], 42,
			"a well-formed business chat link must round-trip its view_count");

	return outcome;
}

TGTestOutcome TGFlattenBusinessTestFlattenLinkReturnsNilForMalformedInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBizFlattenLink(nil) == nil,
			"a nil business chat link must flatten to nil, not crash");
	TGTestExpectTrue(&outcome, TGBizFlattenLink((NSDictionary *)@"not a dictionary") == nil,
			"a non-dictionary business chat link must flatten to nil, not crash");

	NSDictionary *empty = TGBizFlattenLink(@{});
	TGTestExpectTrue(&outcome, empty != nil,
			"an empty but structurally valid business chat link dictionary must still flatten, not be treated as malformed");
	TGTestExpectTrue(&outcome, [empty[@"link"] isEqualToString:@""] && [empty[@"title"] isEqualToString:@""] &&
			[empty[@"text"] isEqualToString:@""],
			"an empty business chat link must default its string fields, not crash on missing keys");
	TGTestExpectEqualInteger(&outcome, [empty[@"viewCount"] integerValue], 0,
			"an empty business chat link must default its view count to 0");

	return outcome;
}

TGTestOutcome TGFlattenBusinessTestFlattenLinkPreservesTextEntities(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entities = @[ @{@"@type" : @"textEntity", @"offset" : @0, @"length" : @5,
		@"type" : @{@"@type" : @"textEntityTypeBold"}} ];
	NSDictionary *link = @{
		@"link" : @"https://t.me/m/abc123",
		@"title" : @"My Link",
		@"text" : @{@"@type" : @"formattedText", @"text" : @"Hello there", @"entities" : entities},
		@"view_count" : @42,
	};

	NSDictionary *flat = TGBizFlattenLink(link);

	TGTestExpectTrue(&outcome, [flat[@"entities"] isEqual:entities],
			"a business chat link's formatting entities must survive flattening so the edit screen can re-save them unchanged");

	NSDictionary *withoutEntities = TGBizFlattenLink(@{
		@"link" : @"https://t.me/m/abc123",
		@"title" : @"My Link",
		@"text" : @{@"@type" : @"formattedText", @"text" : @"Hello there"},
		@"view_count" : @42,
	});
	TGTestExpectTrue(&outcome, [withoutEntities[@"entities"] isEqual:@[]],
			"a business chat link with no entities key must flatten to an empty array, not nil or a crash");

	return outcome;
}
