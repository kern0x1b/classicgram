#import "TGStoryDerivation.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGStoryDerivationText(NSString *value) {
	if (value)
		return value;
	return @"";
}

static NSString *TGStoryDerivationString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGStoryDerivationNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : nil;
}

static NSArray *TGStoryDerivationIdList(NSArray *ids) {
	NSMutableArray *out = [NSMutableArray array];
	for (id one in ids) {
		NSNumber *n = TGStoryDerivationNumber(one);
		if (n)
			[out addObject:n];
	}
	return out;
}

TDStoryList *TGStoryListFor(BOOL archived) {
	if (archived)
		return [[TDStoryListArchive alloc] init];
	return [[TDStoryListMain alloc] init];
}

TDMessageSender *TGStorySenderFor(BOOL isChat, int64_t senderId) {
	if (isChat)
		return [[TDMessageSenderChat alloc] initWithChatId:senderId];
	return [[TDMessageSenderUser alloc] initWithUserId:senderId];
}

TDStoryPrivacySettings *TGStoryPrivacySettingsFor(TGStoryPrivacy privacy, NSArray *userIds) {
	NSArray *ids = TGStoryDerivationIdList(userIds);
	switch (privacy) {
		case TGStoryPrivacyCloseFriends:
			return [[TDStoryPrivacySettingsCloseFriends alloc] init];
		case TGStoryPrivacySelected:
			return [[TDStoryPrivacySettingsSelectedUsers alloc] initWithUserIds:ids];
		case TGStoryPrivacyContacts:
			return [[TDStoryPrivacySettingsContacts alloc] initWithExceptUserIds:ids];
		case TGStoryPrivacyEveryone:
			return [[TDStoryPrivacySettingsEveryone alloc] initWithExceptUserIds:ids];
	}
	return nil;
}

TDInputStoryContent *TGStoryPhotoInputContent(NSString *path) {
	return [[TDInputStoryContentPhoto alloc] initWithPhoto:[[TDInputFileLocal alloc] initWithPath:TGStoryDerivationText(path)]
									addedStickerFileIds:@[]];
}

TDInputStoryContent *TGStoryVideoInputContent(NSString *path, double duration) {
	return [[TDInputStoryContentVideo alloc] initWithVideo:[[TDInputFileLocal alloc] initWithPath:TGStoryDerivationText(path)]
									   addedStickerFileIds:@[]
												  duration:duration > 0.0 ? duration : 0.0
									   coverFrameTimestamp:0.0
											   isAnimation:NO];
}

TDInputStoryContent *TGStoryRepostInputContent(TDStory *source) {
	if (!source)
		return nil;

	TDStoryContent *content = source.content;
	if ([content isKindOfClass:[TDStoryContentVideo class]]) {
		TDStoryContentVideo *videoContent = (TDStoryContentVideo *)content;
		TDStoryVideo *video = videoContent.alternativeVideo ?: videoContent.video;
		if (!video.video)
			return nil;
		return [[TDInputStoryContentVideo alloc] initWithVideo:[[TDInputFileId alloc] initWithIdentifier:video.video.identifier]
										   addedStickerFileIds:@[]
													  duration:video.duration
										   coverFrameTimestamp:0.0
												   isAnimation:NO];
	}

	if ([content isKindOfClass:[TDStoryContentPhoto class]]) {
		TDPhotoSize *biggest = ((TDStoryContentPhoto *)content).photo.sizes.lastObject;
		if (!biggest.photo)
			return nil;
		return [[TDInputStoryContentPhoto alloc] initWithPhoto:[[TDInputFileId alloc] initWithIdentifier:biggest.photo.identifier]
										addedStickerFileIds:@[]];
	}

	return nil;
}

TDInputStoryArea *TGStoryInputArea(NSString *kind,
	double xPercent, double yPercent, double widthPercent, double heightPercent,
	double latitude, double longitude, NSString *url,
	int64_t chatId, int64_t messageId, NSString *reactionEmoji) {
	TDAreaPosition *position = [[TDAreaPosition alloc] initWithXPercentage:xPercent
																		 yPercentage:yPercent
																	 widthPercentage:widthPercent
																	heightPercentage:heightPercent
																	   rotationAngle:0.0
															  cornerRadiusPercentage:0.0];

	TDInputStoryAreaType *type = nil;
	if ([kind isEqualToString:@"location"]) {
		type = [[TDInputStoryAreaTypeLocation alloc]
			initWithLocation:[[TDLocation alloc] initWithLatitude:latitude
													   longitude:longitude
											  horizontalAccuracy:0.0]
					 address:[[TDLocationAddress alloc] initWithCountryCode:@""
																	  state:@""
																	   city:@""
																	 street:@""]];
	} else if ([kind isEqualToString:@"link"]) {
		type = [[TDInputStoryAreaTypeLink alloc] initWithUrl:TGStoryDerivationText(url)];
	} else if ([kind isEqualToString:@"message"]) {
		type = [[TDInputStoryAreaTypeMessage alloc] initWithChatId:chatId messageId:messageId];
	} else if ([kind isEqualToString:@"reaction"]) {
		type = [[TDInputStoryAreaTypeSuggestedReaction alloc]
			initWithReactionType:[[TDReactionTypeEmoji alloc] initWithEmoji:TGStoryDerivationText(reactionEmoji)]
						  isDark:NO
					   isFlipped:NO];
	}
	if (!type)
		return nil;

	return [[TDInputStoryArea alloc] initWithPosition:position type:type];
}

NSDictionary *TGStoryGraphEntry(NSString *key, NSString *title, TDStatisticalGraph *graph) {
	if (!graph)
		return nil;
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphData) {
		return @{
			@"key" : key,
			@"title" : title,
			@"json" : TGStoryDerivationString(((TDStatisticalGraphData *)graph).jsonData),
		};
	}
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphAsync) {
		return @{
			@"key" : key,
			@"title" : title,
			@"token" : TGStoryDerivationString(((TDStatisticalGraphAsync *)graph).token),
		};
	}
	return nil;
}

static TGStoryPrivacy TGStoryPrivacyOf(TDStoryPrivacySettings *settings) {
	switch (settings.kind) {
		case TDStoryPrivacySettingsKindStoryPrivacySettingsCloseFriends:
			return TGStoryPrivacyCloseFriends;
		case TDStoryPrivacySettingsKindStoryPrivacySettingsSelectedUsers:
			return TGStoryPrivacySelected;
		case TDStoryPrivacySettingsKindStoryPrivacySettingsContacts:
			return TGStoryPrivacyContacts;
		case TDStoryPrivacySettingsKindStoryPrivacySettingsEveryone:
		case TDStoryPrivacySettingsKindUnknown:
			return TGStoryPrivacyEveryone;
	}
	return TGStoryPrivacyEveryone;
}

static NSNumber *TGStoryLargestPhotoIdOf(TDPhoto *photo) {
	TDPhotoSize *biggest = photo.sizes.lastObject;
	return biggest.photo ? @(biggest.photo.identifier) : nil;
}

NSString *TGStoryReactionEmojiOf(TDReactionType *type) {
	if (![type isKindOfClass:[TDReactionTypeEmoji class]])
		return @"";
	return ((TDReactionTypeEmoji *)type).emoji ?: @"";
}

int64_t TGStorySenderIdOf(TDMessageSender *sender) {
	if ([sender isKindOfClass:[TDMessageSenderChat class]])
		return ((TDMessageSenderChat *)sender).chatId;
	if ([sender isKindOfClass:[TDMessageSenderUser class]])
		return ((TDMessageSenderUser *)sender).userId;
	return 0;
}

NSDictionary *TGStoryAreaPresentation(TDStoryArea *area) {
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
	TDStoryAreaType *type = area.type;

	if ([type isKindOfClass:[TDStoryAreaTypeLocation class]]) {
		TDStoryAreaTypeLocation *location = (TDStoryAreaTypeLocation *)type;
		kind = @"location";
		latitude = @(location.location.latitude);
		longitude = @(location.location.longitude);
		title = location.address.city ?: @"";
	} else if ([type isKindOfClass:[TDStoryAreaTypeVenue class]]) {
		TDVenue *venue = ((TDStoryAreaTypeVenue *)type).venue;
		kind = @"venue";
		latitude = @(venue.location.latitude);
		longitude = @(venue.location.longitude);
		title = venue.title ?: @"";
		venueProvider = venue.provider ?: @"";
		venueId = venue.identifier ?: @"";
	} else if ([type isKindOfClass:[TDStoryAreaTypeSuggestedReaction class]]) {
		kind = @"reaction";
		emoji = TGStoryReactionEmojiOf(((TDStoryAreaTypeSuggestedReaction *)type).reactionType);
	} else if ([type isKindOfClass:[TDStoryAreaTypeMessage class]]) {
		TDStoryAreaTypeMessage *message = (TDStoryAreaTypeMessage *)type;
		kind = @"message";
		chatId = @(message.chatId);
		messageId = @(message.messageId);
	} else if ([type isKindOfClass:[TDStoryAreaTypeLink class]]) {
		kind = @"link";
		url = ((TDStoryAreaTypeLink *)type).url ?: @"";
	} else if ([type isKindOfClass:[TDStoryAreaTypeWeather class]]) {
		TDStoryAreaTypeWeather *weather = (TDStoryAreaTypeWeather *)type;
		kind = @"weather";
		emoji = weather.emoji ?: @"";
		title = [NSString stringWithFormat:@"%.0f°", weather.temperature];
	} else if ([type isKindOfClass:[TDStoryAreaTypeUpgradedGift class]]) {
		kind = @"gift";
		title = ((TDStoryAreaTypeUpgradedGift *)type).giftName ?: @"";
	}

	TDAreaPosition *position = area.position;
	return @{
		@"kind" : kind,
		@"x" : @(position.xPercentage),
		@"y" : @(position.yPercentage),
		@"width" : @(position.widthPercentage),
		@"height" : @(position.heightPercentage),
		@"rotation" : @(position.rotationAngle),
		@"cornerRadius" : @(position.cornerRadiusPercentage),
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

NSDictionary *TGStoryPresentation(TDStory *story) {
	if (!story.identifier)
		return nil;

	TDStoryContent *content = story.content;
	NSString *kind = @"unsupported";
	NSNumber *photoId = nil;
	NSNumber *videoId = nil;
	NSNumber *duration = @(0);
	NSNumber *width = @(0);
	NSNumber *height = @(0);
	if ([content isKindOfClass:[TDStoryContentPhoto class]]) {
		kind = @"photo";
		photoId = TGStoryLargestPhotoIdOf(((TDStoryContentPhoto *)content).photo);
	} else if ([content isKindOfClass:[TDStoryContentVideo class]]) {
		kind = @"video";
		TDStoryContentVideo *videoContent = (TDStoryContentVideo *)content;
		TDStoryVideo *video = videoContent.alternativeVideo ?: videoContent.video;
		videoId = video.video ? @(video.video.identifier) : nil;
		duration = @(video.duration);
		width = @(video.width);
		height = @(video.height);
		photoId = video.thumbnail.file ? @(video.thumbnail.file.identifier) : nil;
	} else if ([content isKindOfClass:[TDStoryContentLive class]]) {
		kind = @"live";
	}

	TDStoryInteractionInfo *info = story.interactionInfo;
	TDStoryRepostInfo *repost = story.repostInfo;
	NSString *repostFrom = @"";
	if ([repost.origin isKindOfClass:[TDStoryOriginHiddenUser class]])
		repostFrom = ((TDStoryOriginHiddenUser *)repost.origin).posterName ?: @"";

	NSMutableArray *areas = [NSMutableArray array];
	for (TDStoryArea *area in story.areas)
		[areas addObject:TGStoryAreaPresentation(area)];

	TDStoryPrivacySettings *privacy = story.privacySettings;
	NSArray *privacyUserIds = @[];
	NSArray *exceptUserIds = @[];
	if ([privacy isKindOfClass:[TDStoryPrivacySettingsSelectedUsers class]])
		privacyUserIds = ((TDStoryPrivacySettingsSelectedUsers *)privacy).userIds ?: @[];
	if ([privacy isKindOfClass:[TDStoryPrivacySettingsEveryone class]])
		exceptUserIds = ((TDStoryPrivacySettingsEveryone *)privacy).exceptUserIds ?: @[];
	else if ([privacy isKindOfClass:[TDStoryPrivacySettingsContacts class]])
		exceptUserIds = ((TDStoryPrivacySettingsContacts *)privacy).exceptUserIds ?: @[];

	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"id"] = @(story.identifier);
	out[@"chatId"] = @(story.posterChatId);
	out[@"senderId"] = @(TGStorySenderIdOf(story.posterId));
	out[@"date"] = @(story.date);
	out[@"caption"] = story.caption.text ?: @"";
	out[@"kind"] = kind;
	if (photoId)
		out[@"photoId"] = photoId;
	if (videoId)
		out[@"videoId"] = videoId;
	out[@"duration"] = duration;
	out[@"width"] = width;
	out[@"height"] = height;
	out[@"views"] = @(info.viewCount);
	out[@"forwards"] = @(info.forwardCount);
	out[@"reactions"] = @(info.reactionCount);
	out[@"myReaction"] = TGStoryReactionEmojiOf(story.chosenReactionType);
	out[@"privacy"] = @(TGStoryPrivacyOf(privacy));
	out[@"privacyUserIds"] = privacyUserIds;
	out[@"privacyExceptUserIds"] = exceptUserIds;
	out[@"isEdited"] = @(story.isEdited);
	out[@"isBeingPosted"] = @(story.isBeingPosted);
	out[@"isBeingEdited"] = @(story.isBeingEdited);
	out[@"onProfile"] = @(story.isPostedToChatPage);
	out[@"canAddToAlbum"] = @(story.canBeAddedToAlbum);
	out[@"canDelete"] = @(story.canBeDeleted);
	out[@"canEdit"] = @(story.canBeEdited);
	out[@"canForward"] = @(story.canBeForwarded);
	out[@"canReply"] = @(story.canBeReplied);
	out[@"canSetPrivacy"] = @(story.canSetPrivacySettings);
	out[@"canToggleProfile"] = @(story.canToggleIsPostedToChatPage);
	out[@"canGetViewers"] = @(story.canGetInteractions);
	out[@"canGetStatistics"] = @(story.canGetStatistics);
	out[@"expiredViewers"] = @(story.hasExpiredViewers);
	out[@"repostFrom"] = repostFrom;
	out[@"albumIds"] = story.albumIds ?: @[];
	out[@"areas"] = areas;
	return out;
}

NSArray *TGStoriesPresentation(NSArray<TDStory *> *stories) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDStory *story in stories) {
		@autoreleasepool {
			NSDictionary *flat = TGStoryPresentation(story);
			if (flat)
				[out addObject:flat];
		}
	}
	return out;
}

NSDictionary *TGStoryAlbumPresentation(TDStoryAlbum *album) {
	if (!album.identifier)
		return nil;
	return @{
		@"id" : @(album.identifier),
		@"name" : album.name ?: @"",
	};
}

BOOL TGStoryIsVideo(TDStory *story) {
	return [story.content isKindOfClass:[TDStoryContentVideo class]];
}

TDStoryVideo *TGStoryVideoOf(TDStory *story) {
	if (!TGStoryIsVideo(story))
		return nil;
	TDStoryContentVideo *content = (TDStoryContentVideo *)story.content;
	return content.alternativeVideo ?: content.video;
}

NSNumber *TGStoryPhotoFileIdOf(TDStory *story) {
	TDStoryContent *content = story.content;
	if ([content isKindOfClass:[TDStoryContentPhoto class]])
		return TGStoryLargestPhotoIdOf(((TDStoryContentPhoto *)content).photo);
	TDStoryVideo *video = TGStoryVideoOf(story);
	return video.thumbnail.file ? @(video.thumbnail.file.identifier) : nil;
}

NSNumber *TGStoryVideoFileIdOf(TDStory *story) {
	TDStoryVideo *video = TGStoryVideoOf(story);
	return video.video ? @(video.video.identifier) : nil;
}

NSArray *TGStoryPrivacySelectedUserIdsOf(TDStory *story) {
	TDStoryPrivacySettings *privacy = story.privacySettings;
	if ([privacy isKindOfClass:[TDStoryPrivacySettingsSelectedUsers class]])
		return ((TDStoryPrivacySettingsSelectedUsers *)privacy).userIds;
	return @[];
}

NSArray *TGStoryPrivacyExceptUserIdsOf(TDStory *story) {
	TDStoryPrivacySettings *privacy = story.privacySettings;
	if ([privacy isKindOfClass:[TDStoryPrivacySettingsEveryone class]])
		return ((TDStoryPrivacySettingsEveryone *)privacy).exceptUserIds;
	if ([privacy isKindOfClass:[TDStoryPrivacySettingsContacts class]])
		return ((TDStoryPrivacySettingsContacts *)privacy).exceptUserIds;
	return @[];
}

BOOL TGStoryActiveHasUnread(TDChatActiveStories *active) {
	for (TDStoryInfo *info in active.stories) {
		if (info.storyId > active.maxReadStoryId)
			return YES;
	}
	return NO;
}

BOOL TGStoryActiveIsArchived(TDChatActiveStories *active) {
	return active.list.kind == TDStoryListKindStoryListArchive;
}

NSString *TGStoryLimitReason(NSString *type) {
	switch (TDCanPostStoryResultKindForTypeName(type)) {
		case TDCanPostStoryResultKindCanPostStoryResultPremiumNeeded:
			return TGStr_Story_PostError_PremiumNeeded();
		case TDCanPostStoryResultKindCanPostStoryResultBoostNeeded:
			return TGStr_Story_PostError_BoostNeeded();
		case TDCanPostStoryResultKindCanPostStoryResultActiveStoryLimitExceeded:
			return TGStr_Story_PostError_ActiveLimitExceeded();
		case TDCanPostStoryResultKindCanPostStoryResultWeeklyLimitExceeded:
			return TGStr_Story_PostError_WeeklyLimitReached();
		case TDCanPostStoryResultKindCanPostStoryResultMonthlyLimitExceeded:
			return TGStr_Story_PostError_MonthlyLimitReached();
		case TDCanPostStoryResultKindCanPostStoryResultLiveStoryIsActive:
			return TGStr_Story_PostError_LiveStoryActive();
		case TDCanPostStoryResultKindCanPostStoryResultOk:
		case TDCanPostStoryResultKindUnknown:
			return TGStr_Story_PostError_CannotPostNow();
	}
}

static NSString *TGStoryFloodWaitDurationText(NSInteger seconds) {
	if (seconds > 3600)
		return [NSString stringWithFormat:@"%ld hours", (long)(seconds / 3600)];
	if (seconds > 60)
		return [NSString stringWithFormat:@"%ld minutes", (long)(seconds / 60)];
	return [NSString stringWithFormat:@"%ld seconds", (long)seconds];
}

NSString *TGStoryErrorText(NSString *message) {
	if (!message.length)
		return TGStr_Stories_TheStoryCouldNotBePosted();
	if ([message hasPrefix:@"FLOOD_WAIT_"])
		return TGStr_Story_PostError_TooManyAttemptsFormat(TGStoryFloodWaitDurationText([message substringFromIndex:11].integerValue));
	if ([message hasPrefix:@"STORY_SEND_FLOOD_WEEKLY_"])
		return TGStr_Story_PostError_WeeklyLimitReached();
	if ([message hasPrefix:@"STORY_SEND_FLOOD_MONTHLY_"])
		return TGStr_Story_PostError_MonthlyLimitReached();
	if ([message isEqualToString:@"STORIES_TOO_MUCH"])
		return TGStr_Story_PostError_ActiveLimitExceeded();
	if ([message isEqualToString:@"PREMIUM_ACCOUNT_REQUIRED"])
		return TGStr_Story_PostError_PremiumAccountRequired();
	if ([message isEqualToString:@"STORY_PERIOD_INVALID"])
		return TGStr_Story_PostError_PeriodInvalid();
	if ([message isEqualToString:@"BOOSTS_REQUIRED"])
		return TGStr_Story_PostError_BoostNeeded();
	if ([message isEqualToString:@"CHAT_ADMIN_REQUIRED"] || [message isEqualToString:@"CHAT_WRITE_FORBIDDEN"])
		return TGStr_Story_PostError_NotAllowed();
	if ([message isEqualToString:@"MEDIA_EMPTY"] || [message isEqualToString:@"PHOTO_INVALID_DIMENSIONS"] ||
		[message isEqualToString:@"PHOTO_EXT_INVALID"])
		return TGStr_Story_PostError_PhotoRejected();
	if ([message isEqualToString:@"VIDEO_FILE_INVALID"] || [message hasPrefix:@"VIDEO_"])
		return TGStr_Story_PostError_VideoRejected();
	if ([message isEqualToString:@"Request timeout"] || [message isEqualToString:@"Request aborted"])
		return TGStr_Story_PostError_ConnectionDropped();
	return message;
}
