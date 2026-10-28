#import "TGFlattenNotifications.h"
#import "TGClient+Notifications.h"
#import "TGFlattenValues.h"
#import "TDReactionNotificationSource.h"

const NSInteger kNotificationMuteForever = INT32_MAX;

static NSNumber *TGFlatNotifBool(NSDictionary *d, NSString *key) {
	id value = [d isKindOfClass:[NSDictionary class]] ? d[key] : nil;
	return @([value respondsToSelector:@selector(boolValue)] ? TGFlattenBool(value) : NO);
}

static NSNumber *TGFlatNotifInt64(NSDictionary *d, NSString *key) {
	id value = [d isKindOfClass:[NSDictionary class]] ? d[key] : nil;
	if (![value isKindOfClass:[NSNumber class]] && ![value isKindOfClass:[NSString class]])
		return @(0);
	return @(TGFlattenLongLong(value));
}

NSString *TGNotifScopeType(NSString *scope) {
	if ([TGFlattenStringOf(scope) isEqualToString:@"groups"])
		return @"notificationSettingsScopeGroupChats";
	if ([TGFlattenStringOf(scope) isEqualToString:@"channels"])
		return @"notificationSettingsScopeChannelChats";
	return @"notificationSettingsScopePrivateChats";
}

NSString *TGNotifReactionSource(NSString *name) {
	if ([TGFlattenStringOf(name) isEqualToString:@"all"])
		return @"reactionNotificationSourceAll";
	if ([TGFlattenStringOf(name) isEqualToString:@"contacts"])
		return @"reactionNotificationSourceContacts";
	return @"reactionNotificationSourceNone";
}

NSString *TGNotifReactionSourceName(NSDictionary *source) {
	NSString *type = [source isKindOfClass:[NSDictionary class]] ? TGFlattenDictOf(source)[@"@type"] : nil;
	if (TDReactionNotificationSourceKindForTypeName(type) == TDReactionNotificationSourceKindReactionNotificationSourceAll)
		return @"all";
	if (TDReactionNotificationSourceKindForTypeName(type) == TDReactionNotificationSourceKindReactionNotificationSourceContacts)
		return @"contacts";
	return @"none";
}

NSDictionary *TGNotifReactionSettingsFrom(NSDictionary *settings) {
	if (![settings isKindOfClass:[NSDictionary class]])
		settings = @{};
	return @{
		@"messageSource" : TGNotifReactionSourceName(TGFlattenDictOf(settings)[@"message_reaction_source"]),
		@"storySource" : TGNotifReactionSourceName(TGFlattenDictOf(settings)[@"story_reaction_source"]),
		@"pollVoteSource" : TGNotifReactionSourceName(TGFlattenDictOf(settings)[@"poll_vote_source"]),
		@"soundId" : TGFlatNotifInt64(settings, @"sound_id"),
		@"showPreview" : TGFlatNotifBool(settings, @"show_preview"),
	};
}

NSDictionary *TGNotifReactionSettingsMerged(NSDictionary *current, NSDictionary *changes) {
	NSMutableDictionary *merged = [NSMutableDictionary dictionaryWithDictionary:
			[current isKindOfClass:[NSDictionary class]] ? current : @{}];
	if ([changes isKindOfClass:[NSDictionary class]])
		[merged addEntriesFromDictionary:changes];
	NSArray *sourceKeys = @[ @"messageSource", @"storySource", @"pollVoteSource" ];
	for (NSString *key in TGFlattenCollectionOf(sourceKeys)) {
		NSString *value = merged[key];
		if (![value isKindOfClass:[NSString class]] || ![value length])
			merged[key] = @"none";
	}
	if (![TGFlattenDictOf(merged)[@"soundId"] isKindOfClass:[NSNumber class]] &&
		![TGFlattenDictOf(merged)[@"soundId"] isKindOfClass:[NSString class]])
		merged[@"soundId"] = @(0);
	if (![TGFlattenDictOf(merged)[@"showPreview"] respondsToSelector:@selector(boolValue)])
		merged[@"showPreview"] = @YES;
	return merged;
}

NSDictionary *TGNotifReactionSettingsPayload(NSDictionary *settings) {
	NSDictionary *full = TGNotifReactionSettingsMerged(settings, nil);
	return @{
		@"@type" : @"reactionNotificationSettings",
		@"message_reaction_source" : @{@"@type" : TGNotifReactionSource(TGFlattenDictOf(full)[@"messageSource"])},
		@"story_reaction_source" : @{@"@type" : TGNotifReactionSource(TGFlattenDictOf(full)[@"storySource"])},
		@"poll_vote_source" : @{@"@type" : TGNotifReactionSource(TGFlattenDictOf(full)[@"pollVoteSource"])},
		@"sound_id" : @(TGFlattenLongLong(TGFlattenDictOf(full)[@"soundId"])),
		@"show_preview" : @(TGFlattenBool(TGFlattenDictOf(full)[@"showPreview"])),
	};
}

id TGNotifPick(NSDictionary *changes, NSDictionary *current, NSString *key) {
	id value = [changes isKindOfClass:[NSDictionary class]] ? changes[key] : nil;
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	return current[key] ?: @(0);
}