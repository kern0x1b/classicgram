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

NSDictionary *TGBizAwayFrom(NSDictionary *away) {
	if (!away)
		return nil;
	NSDictionary *schedule = TGBizDict(TGFlattenDictOf(away)[@"schedule"]);
	NSString *scheduleType = @"always";
	long long startDate = 0, endDate = 0;
	NSString *tag = [TGFlattenDictOf(schedule)[@"@type"] isKindOfClass:NSString.class] ? TGFlattenDictOf(schedule)[@"@type"] : @"";
	TDBusinessAwayMessageScheduleKind scheduleKind = TDBusinessAwayMessageScheduleKindForTypeName(tag);
	if (scheduleKind == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours)
		scheduleType = @"outsideHours";
	else if (scheduleKind == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom) {
		scheduleType = @"custom";
		startDate = TGFlattenLongLong(TGFlattenDictOf(schedule)[@"start_date"]);
		endDate = TGFlattenLongLong(TGFlattenDictOf(schedule)[@"end_date"]);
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
