#import "TGFlattenMessageContent.h"
#import "TGBase64.h"
#import "TDMessageContent.h"
#import "TDLib.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFMCDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSArray *TGFMCArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static NSString *TGFMCString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static NSNumber *TGFMCNumber(id value) {
	return [value isKindOfClass:[NSNumber class]] ? value : @0;
}

const NSInteger kSelfDestructViewOnce = -1;

TDMessageSelfDestructType *TGMCSelfDestruct(NSInteger seconds) {
	if (seconds == kSelfDestructViewOnce)
		return [[TDMessageSelfDestructTypeImmediately alloc] init];
	if (seconds <= 0)
		return nil;
	return [[TDMessageSelfDestructTypeTimer alloc] initWithSelfDestructTime:(int32_t)seconds];
}

NSString *TGMCEntityKind(NSString *typeName) {
	if ([typeName hasPrefix:@"textEntityType"])
		return [typeName substringFromIndex:14];
	return typeName ?: @"";
}

NSArray *TGMCFlattenEntities(id rawEntities) {
	NSArray *entities = TGFMCArray(rawEntities);
	NSMutableArray *out = [NSMutableArray array];
	for (id item in TGFlattenCollectionOf(entities)) {
		NSDictionary *entity = TGFMCDict(item);
		NSDictionary *type = TGFMCDict(TGFlattenDictOf(entity)[@"type"]);
		if (!entity || !type)
			continue;
		[out addObject:@{
			@"offset" : TGFMCNumber(TGFlattenDictOf(entity)[@"offset"]),
			@"length" : TGFMCNumber(TGFlattenDictOf(entity)[@"length"]),
			@"kind" : TGMCEntityKind(TGFMCString(TGFlattenDictOf(type)[@"@type"])),
			@"url" : TGFMCString(TGFlattenDictOf(type)[@"url"]),
			@"userId" : TGFMCNumber(TGFlattenDictOf(type)[@"user_id"]),
			@"language" : TGFMCString(TGFlattenDictOf(type)[@"language"]),
			@"timestamp" : TGFMCNumber(TGFlattenDictOf(type)[@"media_timestamp"]),
			@"unixTime" : TGFMCNumber(TGFlattenDictOf(type)[@"unix_time"]),
			@"customEmojiId" : @(TGFlattenLongLong(TGFlattenDictOf(type)[@"custom_emoji_id"])),
		}];
	}
	return out;
}

BOOL TGMCHasMediaInfo(NSDictionary *message) {
	NSDictionary *content = TGFMCDict(TGFlattenDictOf(message)[@"content"]);
	if (![TGFlattenCollectionOf(content) count])
		return NO;
	switch (TDMessageContentKindForTypeName(TGFMCString(TGFlattenDictOf(content)[@"@type"]))) {
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageAnimatedEmoji:
			return YES;
		default:
			return NO;
	}
}
