#import "TGStoryDerivation.h"
#import "TDStoryList.h"
#import "TDStoryListMain.h"
#import "TDStoryListArchive.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDStoryPrivacySettings.h"
#import "TDStoryPrivacySettingsCloseFriends.h"
#import "TDStoryPrivacySettingsSelectedUsers.h"
#import "TDStoryPrivacySettingsContacts.h"
#import "TDStoryPrivacySettingsEveryone.h"
#import "TDInputStoryContent.h"
#import "TDInputStoryContentPhoto.h"
#import "TDInputStoryContentVideo.h"
#import "TDInputFile.h"
#import "TDInputFileLocal.h"
#import "TDInputFileId.h"
#import "TDInputStoryArea.h"
#import "TDInputStoryAreaType.h"
#import "TDInputStoryAreaTypeLink.h"
#import "TDInputStoryAreaTypeLocation.h"
#import "TDInputStoryAreaTypeMessage.h"
#import "TDInputStoryAreaTypeSuggestedReaction.h"
#import "TDStoryAreaPosition.h"
#import "TDLocation.h"
#import "TDLocationAddress.h"
#import "TDReactionType.h"
#import "TDReactionTypeEmoji.h"
#import "TDStatisticalGraph.h"

static NSString *TGStoryDerivationText(NSString *value) {
	if (value)
		return value;
	return @"";
}

static NSDictionary *TGStoryDerivationDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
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

TDStoryPrivacySettings *TGStoryPrivacySettingsFor(NSString *privacy, NSArray *userIds) {
	NSArray *ids = TGStoryDerivationIdList(userIds);
	if ([privacy isEqualToString:@"closeFriends"])
		return [[TDStoryPrivacySettingsCloseFriends alloc] init];
	if ([privacy isEqualToString:@"selected"])
		return [[TDStoryPrivacySettingsSelectedUsers alloc] initWithUserIds:ids];
	if ([privacy isEqualToString:@"contacts"])
		return [[TDStoryPrivacySettingsContacts alloc] initWithExceptUserIds:ids];
	return [[TDStoryPrivacySettingsEveryone alloc] initWithExceptUserIds:ids];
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

TDInputStoryContent *TGStoryRepostInputContent(NSDictionary *source) {
	NSDictionary *story = TGStoryDerivationDict(source);
	if (!story)
		return nil;

	NSString *kind = TGStoryDerivationString(story[@"kind"]);
	if ([kind isEqualToString:@"video"]) {
		NSNumber *videoId = TGStoryDerivationNumber(story[@"videoId"]);
		if (!videoId)
			return nil;
		NSNumber *duration = TGStoryDerivationNumber(story[@"duration"]);
		return [[TDInputStoryContentVideo alloc] initWithVideo:[[TDInputFileId alloc] initWithIdentifier:videoId.intValue]
										   addedStickerFileIds:@[]
													  duration:duration.doubleValue
										   coverFrameTimestamp:0.0
												   isAnimation:NO];
	}

	if ([kind isEqualToString:@"photo"]) {
		NSNumber *photoId = TGStoryDerivationNumber(story[@"photoId"]);
		if (!photoId)
			return nil;
		return [[TDInputStoryContentPhoto alloc] initWithPhoto:[[TDInputFileId alloc] initWithIdentifier:photoId.intValue]
										addedStickerFileIds:@[]];
	}

	return nil;
}

TDInputStoryArea *TGStoryInputArea(NSString *kind,
	double xPercent, double yPercent, double widthPercent, double heightPercent,
	double latitude, double longitude, NSString *url,
	int64_t chatId, int64_t messageId, NSString *reactionEmoji) {
	TDStoryAreaPosition *position = [[TDStoryAreaPosition alloc] initWithXPercentage:xPercent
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
	NSDictionary *g = graph.rawJSON;
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphData) {
		return @{
			@"key" : key,
			@"title" : title,
			@"json" : TGStoryDerivationString(g[@"json_data"]),
		};
	}
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphAsync) {
		return @{
			@"key" : key,
			@"title" : title,
			@"token" : TGStoryDerivationString(g[@"token"]),
		};
	}
	return nil;
}
