#import "TGFlattenStory.h"
#import "TGLocalization.h"
#import "TDStoryPrivacySettings.h"
#import "TDCanPostStoryResult.h"
#import "TDStoryAreaType.h"
#import "TDStoryContent.h"
#import "TDStoryOrigin.h"
#import "TDMessageSender.h"
#import "TGFlattenValues.h"

static NSArray *TGStoryArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : @[];
}

static NSDictionary *TGStoryDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGStoryString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGStoryNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : nil;
}

static NSArray *TGStoryIdList(NSArray *ids) {
	NSMutableArray *out = [NSMutableArray array];
	for (id one in TGFlattenCollectionOf(TGStoryArray(ids))) {
		NSNumber *n = TGStoryNumber(one);
		if (n)
			[out addObject:n];
	}
	return out;
}

int64_t TGStorySenderId(NSDictionary *sender) {
	NSDictionary *s = TGStoryDict(sender);
	if (!s)
		return 0;
	if (TDMessageSenderKindForTypeName(TGFlattenDictOf(s)[@"@type"]) == TDMessageSenderKindMessageSenderChat)
		return TGFlattenLongLong(TGStoryNumber(TGFlattenDictOf(s)[@"chat_id"]));
	return TGFlattenLongLong(TGStoryNumber(TGFlattenDictOf(s)[@"user_id"]));
}

NSDictionary *TGStoryPrivacyRules(NSString *privacy, NSArray *userIds) {
	NSArray *ids = TGStoryIdList(userIds);
	if ([TGFlattenStringOf(privacy) isEqualToString:@"closeFriends"])
		return @{@"@type" : @"storyPrivacySettingsCloseFriends"};
	if ([TGFlattenStringOf(privacy) isEqualToString:@"selected"])
		return @{@"@type" : @"storyPrivacySettingsSelectedUsers", @"user_ids" : ids};
	if ([TGFlattenStringOf(privacy) isEqualToString:@"contacts"])
		return @{@"@type" : @"storyPrivacySettingsContacts", @"except_user_ids" : ids};
	return @{@"@type" : @"storyPrivacySettingsEveryone", @"except_user_ids" : ids};
}

NSString *TGStoryPrivacyName(NSDictionary *settings) {
	NSString *t = TGFlattenStringOf(TGFlattenDictOf(TGStoryDict(settings))[@"@type"]);
	switch (TDStoryPrivacySettingsKindForTypeName(t)) {
		case TDStoryPrivacySettingsKindStoryPrivacySettingsCloseFriends:
			return @"closeFriends";
		case TDStoryPrivacySettingsKindStoryPrivacySettingsSelectedUsers:
			return @"selected";
		case TDStoryPrivacySettingsKindStoryPrivacySettingsContacts:
			return @"contacts";
		case TDStoryPrivacySettingsKindStoryPrivacySettingsEveryone:
			return @"everyone";
		case TDStoryPrivacySettingsKindUnknown:
			break;
	}
	return @"";
}

NSString *TGStoryLimitReason(NSString *type) {
	switch (TDCanPostStoryResultKindForTypeName(type)) {
		case TDCanPostStoryResultKindCanPostStoryResultPremiumNeeded:
			return TGL(@"Story.PostError.PremiumNeeded", @"Posting more stories requires Telegram Premium.");
		case TDCanPostStoryResultKindCanPostStoryResultBoostNeeded:
			return TGL(@"Story.PostError.BoostNeeded", @"This channel needs more boosts before it can post stories.");
		case TDCanPostStoryResultKindCanPostStoryResultActiveStoryLimitExceeded:
			return TGL(@"Story.PostError.ActiveLimitExceeded", @"Too many active stories. Delete one first.");
		case TDCanPostStoryResultKindCanPostStoryResultWeeklyLimitExceeded:
			return TGL(@"Story.PostError.WeeklyLimitReached", @"The weekly story limit has been reached.");
		case TDCanPostStoryResultKindCanPostStoryResultMonthlyLimitExceeded:
			return TGL(@"Story.PostError.MonthlyLimitReached", @"The monthly story limit has been reached.");
		case TDCanPostStoryResultKindCanPostStoryResultLiveStoryIsActive:
			return TGL(@"Story.PostError.LiveStoryActive", @"A live story is still running.");
		case TDCanPostStoryResultKindCanPostStoryResultOk:
		case TDCanPostStoryResultKindUnknown:
			break;
	}
	return TGL(@"Story.PostError.CannotPostNow", @"Stories cannot be posted right now.");
}

static NSString *TGStoryFloodWaitDurationText(NSInteger seconds) {
	if (seconds > 3600)
		return [NSString stringWithFormat:@"%ld hours", (long)(seconds / 3600)];
	if (seconds > 60)
		return [NSString stringWithFormat:@"%ld minutes", (long)(seconds / 60)];
	return [NSString stringWithFormat:@"%ld seconds", (long)seconds];
}

NSString *TGStoryErrorText(NSDictionary *error) {
	NSDictionary *e = TGStoryDict(error);
	NSString *message = TGStoryString(TGFlattenDictOf(e)[@"message"]);
	if (!TGFlattenLength(message))
		return TGL(@"Stories.TheStoryCouldNotBePosted", @"The story could not be posted.");

	if ([message hasPrefix:@"FLOOD_WAIT_"]) {
		NSInteger seconds = TGFlattenInteger([message substringFromIndex:11]);
		return [NSString stringWithFormat:TGL(@"Story.PostError.TooManyAttemptsFormat", @"Too many attempts. Try again in %@."),
			TGStoryFloodWaitDurationText(seconds)];
	}
	if ([message hasPrefix:@"STORY_SEND_FLOOD_WEEKLY_"])
		return TGL(@"Story.PostError.WeeklyLimitReached", @"The weekly story limit has been reached.");
	if ([message hasPrefix:@"STORY_SEND_FLOOD_MONTHLY_"])
		return TGL(@"Story.PostError.MonthlyLimitReached", @"The monthly story limit has been reached.");
	if ([TGFlattenStringOf(message) isEqualToString:@"STORIES_TOO_MUCH"])
		return TGL(@"Story.PostError.ActiveLimitExceeded", @"Too many active stories. Delete one first.");
	if ([TGFlattenStringOf(message) isEqualToString:@"PREMIUM_ACCOUNT_REQUIRED"])
		return TGL(@"Story.PostError.PremiumAccountRequired", @"This needs Telegram Premium.");
	if ([TGFlattenStringOf(message) isEqualToString:@"STORY_PERIOD_INVALID"])
		return TGL(@"Story.PostError.PeriodInvalid", @"That expiry needs Telegram Premium. Post for 24 hours instead.");
	if ([TGFlattenStringOf(message) isEqualToString:@"BOOSTS_REQUIRED"])
		return TGL(@"Story.PostError.BoostNeeded", @"This channel needs more boosts before it can post stories.");
	if ([TGFlattenStringOf(message) isEqualToString:@"CHAT_ADMIN_REQUIRED"] ||
		[TGFlattenStringOf(message) isEqualToString:@"CHAT_WRITE_FORBIDDEN"])
		return TGL(@"Story.PostError.NotAllowed", @"You are not allowed to post stories here.");
	if ([TGFlattenStringOf(message) isEqualToString:@"MEDIA_EMPTY"] ||
		[TGFlattenStringOf(message) isEqualToString:@"PHOTO_INVALID_DIMENSIONS"] ||
		[TGFlattenStringOf(message) isEqualToString:@"PHOTO_EXT_INVALID"])
		return TGL(@"Story.PostError.PhotoRejected", @"Telegram rejected that picture.");
	if ([TGFlattenStringOf(message) isEqualToString:@"VIDEO_FILE_INVALID"] ||
		[message hasPrefix:@"VIDEO_"])
		return TGL(@"Story.PostError.VideoRejected", @"Telegram rejected that video. Stories need a short MP4.");
	if ([TGFlattenStringOf(message) isEqualToString:@"Request timeout"] ||
		[TGFlattenStringOf(message) isEqualToString:@"Request aborted"])
		return TGL(@"Story.PostError.ConnectionDropped", @"The connection dropped before the story went out.");
	return message;
}

NSString *TGStoryReactionEmoji(NSDictionary *type) {
	NSDictionary *t = TGStoryDict(type);
	if (!t)
		return @"";
	return TGStoryString(TGFlattenDictOf(t)[@"emoji"]);
}

NSNumber *TGStoryLargestPhotoId(NSDictionary *photo) {
	NSArray *sizes = TGStoryArray(TGFlattenDictOf(TGStoryDict(photo))[@"sizes"]);
	if (![TGFlattenCollectionOf(sizes) count])
		return nil;
	NSDictionary *biggest = TGStoryDict([sizes lastObject]);
	return TGStoryNumber(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(biggest)[@"photo"]))[@"id"]);
}

NSDictionary *TGStoryAreaFlattened(NSDictionary *raw) {
	NSDictionary *area = TGStoryDict(raw);
	if (!area)
		return nil;
	NSDictionary *position = TGStoryDict(TGFlattenDictOf(area)[@"position"]);
	NSDictionary *type = TGStoryDict(TGFlattenDictOf(area)[@"type"]);
	NSString *rawType = TGStoryString(TGFlattenDictOf(type)[@"@type"]);

	NSString *kind = @"unsupported";
	NSString *url = @"";
	NSString *emoji = @"";
	NSString *title = @"";
	NSNumber *latitude = nil;
	NSNumber *longitude = nil;
	NSNumber *chatId = nil;
	NSNumber *messageId = nil;
	NSString *venueProvider = @"";
	NSString *venueId = @"";

	switch (TDStoryAreaTypeKindForTypeName(rawType)) {
		case TDStoryAreaTypeKindStoryAreaTypeLocation: {
			kind = @"location";
			NSDictionary *location = TGStoryDict(TGFlattenDictOf(type)[@"location"]);
			latitude = TGStoryNumber(TGFlattenDictOf(location)[@"latitude"]);
			longitude = TGStoryNumber(TGFlattenDictOf(location)[@"longitude"]);
			title = TGStoryString(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(type)[@"address"]))[@"city"]);
			break;
		}
		case TDStoryAreaTypeKindStoryAreaTypeVenue: {
			kind = @"venue";
			NSDictionary *venue = TGStoryDict(TGFlattenDictOf(type)[@"venue"]);
			NSDictionary *location = TGStoryDict(TGFlattenDictOf(venue)[@"location"]);
			latitude = TGStoryNumber(TGFlattenDictOf(location)[@"latitude"]);
			longitude = TGStoryNumber(TGFlattenDictOf(location)[@"longitude"]);
			title = TGStoryString(TGFlattenDictOf(venue)[@"title"]);
			venueProvider = TGStoryString(TGFlattenDictOf(venue)[@"provider"]) ?: @"";
			venueId = TGStoryString(TGFlattenDictOf(venue)[@"id"]) ?: @"";
			break;
		}
		case TDStoryAreaTypeKindStoryAreaTypeSuggestedReaction: {
			kind = @"reaction";
			emoji = TGStoryReactionEmoji(TGFlattenDictOf(type)[@"reaction_type"]);
			break;
		}
		case TDStoryAreaTypeKindStoryAreaTypeMessage: {
			kind = @"message";
			chatId = TGStoryNumber(TGFlattenDictOf(type)[@"chat_id"]);
			messageId = TGStoryNumber(TGFlattenDictOf(type)[@"message_id"]);
			break;
		}
		case TDStoryAreaTypeKindStoryAreaTypeLink: {
			kind = @"link";
			url = TGStoryString(TGFlattenDictOf(type)[@"url"]);
			break;
		}
		case TDStoryAreaTypeKindStoryAreaTypeWeather: {
			kind = @"weather";
			emoji = TGStoryString(TGFlattenDictOf(type)[@"emoji"]);
			title = [NSString stringWithFormat:@"%.0f°",
				TGFlattenDouble(TGStoryNumber(TGFlattenDictOf(type)[@"temperature"]))];
			break;
		}
		case TDStoryAreaTypeKindStoryAreaTypeUpgradedGift: {
			kind = @"gift";
			title = TGStoryString(TGFlattenDictOf(type)[@"gift_name"]);
			break;
		}
		case TDStoryAreaTypeKindUnknown:
			break;
	}

	return @{
		@"kind" : kind,
		@"x" : TGStoryNumber(TGFlattenDictOf(position)[@"x_percentage"]) ?: @(0),
		@"y" : TGStoryNumber(TGFlattenDictOf(position)[@"y_percentage"]) ?: @(0),
		@"width" : TGStoryNumber(TGFlattenDictOf(position)[@"width_percentage"]) ?: @(0),
		@"height" : TGStoryNumber(TGFlattenDictOf(position)[@"height_percentage"]) ?: @(0),
		@"rotation" : TGStoryNumber(TGFlattenDictOf(position)[@"rotation_angle"]) ?: @(0),
		@"cornerRadius" : TGStoryNumber(TGFlattenDictOf(position)[@"corner_radius_percentage"]) ?: @(0),
		@"url" : url,
		@"emoji" : emoji,
		@"title" : title,
		@"latitude" : latitude ?: @(0),
		@"longitude" : longitude ?: @(0),
		@"chatId" : chatId ?: @(0),
		@"messageId" : messageId ?: @(0),
		@"venueProvider" : venueProvider,
		@"venueId" : venueId,
	};
}

NSDictionary *TGStoryFlattened(NSDictionary *raw) {
	NSDictionary *story = TGStoryDict(raw);
	if (!story || !TGStoryNumber(TGFlattenDictOf(story)[@"id"]))
		return nil;

	NSDictionary *content = TGStoryDict(TGFlattenDictOf(story)[@"content"]);
	NSString *contentType = TGStoryString(TGFlattenDictOf(content)[@"@type"]);
	NSString *kind = @"unsupported";
	NSNumber *photoId = nil;
	NSNumber *videoId = nil;
	NSNumber *duration = @(0);
	NSNumber *width = @(0);
	NSNumber *height = @(0);

	switch (TDStoryContentKindForTypeName(contentType)) {
		case TDStoryContentKindStoryContentPhoto: {
			kind = @"photo";
			photoId = TGStoryLargestPhotoId(TGFlattenDictOf(content)[@"photo"]);
			break;
		}
		case TDStoryContentKindStoryContentVideo: {
			kind = @"video";
			NSDictionary *video = TGStoryDict(TGFlattenDictOf(content)[@"alternative_video"]) ?: TGStoryDict(TGFlattenDictOf(content)[@"video"]);
			videoId = TGStoryNumber(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(video)[@"video"]))[@"id"]);
			duration = TGStoryNumber(TGFlattenDictOf(video)[@"duration"]) ?: @(0);
			width = TGStoryNumber(TGFlattenDictOf(video)[@"width"]) ?: @(0);
			height = TGStoryNumber(TGFlattenDictOf(video)[@"height"]) ?: @(0);
			NSDictionary *thumbnail = TGStoryDict(TGFlattenDictOf(video)[@"thumbnail"]);
			photoId = TGStoryNumber(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(thumbnail)[@"file"]))[@"id"]);
			break;
		}
		case TDStoryContentKindStoryContentLive:
			kind = @"live";
			break;
		case TDStoryContentKindUnknown:
		case TDStoryContentKindStoryContentUnsupported:
			break;
	}

	NSDictionary *info = TGStoryDict(TGFlattenDictOf(story)[@"interaction_info"]);
	NSDictionary *repost = TGStoryDict(TGFlattenDictOf(story)[@"repost_info"]);
	NSDictionary *origin = TGStoryDict(TGFlattenDictOf(repost)[@"origin"]);
	NSString *repostFrom = @"";
	if (TDStoryOriginKindForTypeName(TGFlattenDictOf(origin)[@"@type"]) == TDStoryOriginKindStoryOriginHiddenUser)
		repostFrom = TGStoryString(TGFlattenDictOf(origin)[@"poster_name"]);

	NSMutableArray *areas = [NSMutableArray array];
	for (NSDictionary *area in TGFlattenCollectionOf(TGStoryArray(TGFlattenDictOf(story)[@"areas"]))) {
		NSDictionary *flat = TGStoryAreaFlattened(area);
		if (flat)
			[areas addObject:flat];
	}

	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"id"] = TGStoryNumber(TGFlattenDictOf(story)[@"id"]) ?: @(0);
	out[@"chatId"] = TGStoryNumber(TGFlattenDictOf(story)[@"poster_chat_id"]) ?: @(0);
	out[@"senderId"] = @(TGStorySenderId(TGFlattenDictOf(story)[@"poster_id"]));
	out[@"date"] = TGStoryNumber(TGFlattenDictOf(story)[@"date"]) ?: @(0);
	out[@"caption"] = TGStoryString(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(story)[@"caption"]))[@"text"]);
	out[@"kind"] = kind;
	if (photoId)
		out[@"photoId"] = photoId;
	if (videoId)
		out[@"videoId"] = videoId;
	out[@"duration"] = duration;
	out[@"width"] = width;
	out[@"height"] = height;
	out[@"views"] = TGStoryNumber(TGFlattenDictOf(info)[@"view_count"]) ?: @(0);
	out[@"forwards"] = TGStoryNumber(TGFlattenDictOf(info)[@"forward_count"]) ?: @(0);
	out[@"reactions"] = TGStoryNumber(TGFlattenDictOf(info)[@"reaction_count"]) ?: @(0);
	out[@"myReaction"] = TGStoryReactionEmoji(TGFlattenDictOf(story)[@"chosen_reaction_type"]);
	out[@"privacy"] = TGStoryPrivacyName(TGFlattenDictOf(story)[@"privacy_settings"]);
	out[@"privacyUserIds"] = TGStoryIdList(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(story)[@"privacy_settings"]))[@"user_ids"]);
	out[@"privacyExceptUserIds"] = TGStoryIdList(TGFlattenDictOf(TGStoryDict(TGFlattenDictOf(story)[@"privacy_settings"]))[@"except_user_ids"]);
	out[@"isEdited"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"is_edited"]));
	out[@"isBeingPosted"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"is_being_posted"]));
	out[@"isBeingEdited"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"is_being_edited"]));
	out[@"onProfile"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"is_posted_to_chat_page"]));
	out[@"canAddToAlbum"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_be_added_to_album"]));
	out[@"canDelete"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_be_deleted"]));
	out[@"canEdit"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_be_edited"]));
	out[@"canForward"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_be_forwarded"]));
	out[@"canReply"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_be_replied"]));
	out[@"canSetPrivacy"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_set_privacy_settings"]));
	out[@"canToggleProfile"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_toggle_is_posted_to_chat_page"]));
	out[@"canGetViewers"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_get_interactions"]));
	out[@"canGetStatistics"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"can_get_statistics"]));
	out[@"expiredViewers"] = @(TGFlattenBool(TGFlattenDictOf(story)[@"has_expired_viewers"]));
	out[@"repostFrom"] = repostFrom;
	out[@"albumIds"] = TGStoryIdList(TGFlattenDictOf(story)[@"album_ids"]);
	out[@"areas"] = areas;
	return out;
}

NSArray *TGStoriesFlattened(NSArray *list) {
	NSMutableArray *out = [NSMutableArray array];
	for (NSDictionary *one in TGFlattenCollectionOf(TGStoryArray(list))) {
		@autoreleasepool {
			NSDictionary *flat = TGStoryFlattened(one);
			if (flat)
				[out addObject:flat];
		}
	}
	return out;
}

NSDictionary *TGStoryAlbumFlattened(NSDictionary *raw) {
	NSDictionary *album = TGStoryDict(raw);
	if (!album || !TGStoryNumber(TGFlattenDictOf(album)[@"id"]))
		return nil;
	return @{
		@"id" : TGStoryNumber(TGFlattenDictOf(album)[@"id"]),
		@"name" : TGStoryString(TGFlattenDictOf(album)[@"name"]),
	};
}

NSString *TGStoryNetworkType(NSString *type) {
	NSString *lower = [(type ?: @"") lowercaseString];
	if ([TGFlattenStringOf(lower) isEqualToString:@"wifi"])
		return @"networkTypeWiFi";
	if ([TGFlattenStringOf(lower) isEqualToString:@"roaming"] || [TGFlattenStringOf(lower) isEqualToString:@"mobileroaming"])
		return @"networkTypeMobileRoaming";
	if ([TGFlattenStringOf(lower) isEqualToString:@"other"])
		return @"networkTypeOther";
	if ([TGFlattenStringOf(lower) isEqualToString:@"none"])
		return @"networkTypeNone";
	return @"networkTypeMobile";
}
