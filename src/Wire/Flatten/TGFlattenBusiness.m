#import "TGFlattenBusiness.h"
#import "TGFlattenValues.h"
#import "TDBusinessAwayMessageSchedule.h"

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

NSDictionary *TGBizRecipientsInput(NSDictionary *recipients) {
	return @{
		@"@type" : @"businessRecipients",
		@"chat_ids" : TGBizArray(TGFlattenDictOf(recipients)[@"chatIds"]),
		@"excluded_chat_ids" : TGBizArray(TGFlattenDictOf(recipients)[@"excludedChatIds"]),
		@"select_existing_chats" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"existingChats"])),
		@"select_new_chats" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"newChats"])),
		@"select_contacts" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"contacts"])),
		@"select_non_contacts" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"nonContacts"])),
		@"exclude_selected" : @(TGFlattenBool(TGFlattenDictOf(recipients)[@"excludeSelected"])),
	};
}

NSDictionary *TGBizAwayFrom(NSDictionary *away) {
	if (!away)
		return nil;
	NSDictionary *schedule = TGBizDict(TGFlattenDictOf(away)[@"schedule"]);
	NSString *scheduleType = @"always";
	long long startDate = 0, endDate = 0;
	NSString *tag = [TGFlattenDictOf(schedule)[@"@type"] isKindOfClass:NSString.class] ? TGFlattenDictOf(schedule)[@"@type"] : @"";
	switch (TDBusinessAwayMessageScheduleKindForTypeName(tag)) {
		case TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours:
			scheduleType = @"outsideHours";
			break;
		case TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom: {
			scheduleType = @"custom";
			startDate = TGFlattenLongLong(TGFlattenDictOf(schedule)[@"start_date"]);
			endDate = TGFlattenLongLong(TGFlattenDictOf(schedule)[@"end_date"]);
			break;
		}
		case TDBusinessAwayMessageScheduleKindUnknown:
		case TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways:
			break;
	}
	return @{
		@"enabled" : @YES,
		@"shortcutId" : @(TGFlattenInteger(TGFlattenDictOf(away)[@"shortcut_id"])),
		@"recipients" : TGBizRecipientsFrom(TGBizDict(TGFlattenDictOf(away)[@"recipients"])),
		@"schedule" : scheduleType,
		@"startDate" : @(startDate),
		@"endDate" : @(endDate),
		@"offlineOnly" : @(TGFlattenBool(TGFlattenDictOf(away)[@"offline_only"])),
	};
}

NSDictionary *TGBizOpeningHoursFrom(NSDictionary *hours) {
	if (!hours)
		return nil;
	NSMutableArray *days = [NSMutableArray arrayWithCapacity:7];
	for (NSInteger day = 0; day < 7; day++)
		[days addObject:[NSMutableDictionary dictionaryWithDictionary:@{
			@"open" : @NO,
			@"startMinute" : @(9 * 60),
			@"endMinute" : @(18 * 60),
			@"intervals" : @[],
		}]];
	for (id entry in TGFlattenCollectionOf(([TGFlattenDictOf(hours)[@"opening_hours"] isKindOfClass:NSArray.class] ? TGFlattenDictOf(hours)[@"opening_hours"] : @[]))) {
		NSDictionary *interval = TGBizDict(entry);
		if (!interval)
			continue;
		NSInteger start = TGFlattenInteger(TGFlattenDictOf(interval)[@"start_minute"]);
		NSInteger end = TGFlattenInteger(TGFlattenDictOf(interval)[@"end_minute"]);
		NSInteger startDay = start / (24 * 60);
		if (startDay < 0 || startDay > 6 || end <= start)
			continue;
		NSInteger cursor = start;
		while (cursor < end) {
			NSInteger rawDay = cursor / (24 * 60);
			NSInteger day = ((rawDay % 7) + 7) % 7;
			NSInteger dayBoundary = (rawDay + 1) * 24 * 60;
			NSInteger segmentEnd = MIN(end, dayBoundary);
			NSInteger relativeStart = cursor - rawDay * 24 * 60;
			NSInteger relativeEnd = segmentEnd - rawDay * 24 * 60;
			NSMutableDictionary *slot = days[(NSUInteger)day];
			NSMutableArray *intervals = [TGFlattenDictOf(slot)[@"intervals"] mutableCopy];
			[intervals addObject:@{
				@"startMinute" : @(relativeStart),
				@"endMinute" : @(relativeEnd),
			}];
			slot[@"intervals"] = intervals;
			if (!TGFlattenBool(TGFlattenDictOf(slot)[@"open"])) {
				slot[@"open"] = @YES;
				slot[@"startMinute"] = @(relativeStart);
				slot[@"endMinute"] = @(relativeEnd);
			}
			cursor = segmentEnd;
		}
	}
	BOOL hasComplexSchedule = NO;
	for (NSMutableDictionary *slot in TGFlattenCollectionOf(days)) {
		if ([TGFlattenCollectionOf(TGFlattenDictOf(slot)[@"intervals"]) count] > 1) {
			hasComplexSchedule = YES;
			break;
		}
	}
	return @{
		@"timeZoneId" : [TGFlattenDictOf(hours)[@"time_zone_id"] isKindOfClass:NSString.class] ? TGFlattenDictOf(hours)[@"time_zone_id"] : @"",
		@"days" : days,
		@"hasComplexSchedule" : @(hasComplexSchedule),
	};
}

static NSArray *TGBizRightsKeys(void) {
	static NSArray *pairs = nil;
	if (!pairs)
		pairs = @[
			@[ @"canReply", @"can_reply" ],
			@[ @"canReadMessages", @"can_read_messages" ],
			@[ @"canDeleteSentMessages", @"can_delete_sent_messages" ],
			@[ @"canDeleteAllMessages", @"can_delete_all_messages" ],
			@[ @"canEditName", @"can_edit_name" ],
			@[ @"canEditBio", @"can_edit_bio" ],
			@[ @"canEditProfilePhoto", @"can_edit_profile_photo" ],
			@[ @"canEditUsername", @"can_edit_username" ],
			@[ @"canViewGiftsAndStars", @"can_view_gifts_and_stars" ],
			@[ @"canSellGifts", @"can_sell_gifts" ],
			@[ @"canChangeGiftSettings", @"can_change_gift_settings" ],
			@[ @"canTransferAndUpgradeGifts", @"can_transfer_and_upgrade_gifts" ],
			@[ @"canTransferStars", @"can_transfer_stars" ],
			@[ @"canManageStories", @"can_manage_stories" ],
		];
	return pairs;
}

NSDictionary *TGBizRightsFrom(NSDictionary *rights) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	for (NSArray *pair in TGFlattenCollectionOf(TGBizRightsKeys()))
		out[pair[0]] = @(TGFlattenBool(rights[pair[1]]));
	return out;
}

NSDictionary *TGBizRightsInput(NSDictionary *rights) {
	NSMutableDictionary *out = [NSMutableDictionary dictionaryWithDictionary:@{@"@type" : @"businessBotRights"}];
	for (NSArray *pair in TGFlattenCollectionOf(TGBizRightsKeys()))
		out[pair[1]] = @(TGFlattenBool(rights[pair[0]]));
	return out;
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
