#import "TDChat.h"
#import "tg_flatten_message_fixture.h"
#import "TGFlattenValues.h"
#import "TDLib.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"

static NSDictionary *TGFlattenMessageFixtureContent(NSDictionary *flat) {
	NSMutableDictionary *content = [@{@"@type" : flat[@"kind"] ?: @"messageText"} mutableCopy];
	if ([flat[@"kind"] isEqualToString:@"messagePhoto"])
		content[@"photo"] = @{@"@type" : @"photo", @"sizes" : @[@{@"@type" : @"photoSize", @"type" : @"m",
			@"photo" : @{@"@type" : @"file", @"id" : flat[@"photoId"] ?: @0},
			@"width" : flat[@"photoWidth"] ?: @0, @"height" : flat[@"photoHeight"] ?: @0}]};
	if ([flat[@"kind"] isEqualToString:@"messageLiveLocation"]) {
		content[@"location"] = @{@"@type" : @"liveLocation", @"live_period" : flat[@"livePeriod"] ?: @0};
		content[@"expires_in"] = flat[@"expiresIn"] ?: @0;
	}
	return content;
}

NSDictionary *TGFlattenMessageFixtureWithTypedMessage(NSDictionary *flat) {
	if (flat[TGMessageModelKey])
		return flat;
	NSMutableDictionary *withTyped = [flat mutableCopy];
	withTyped[TGMessageModelKey] = [TDMessage objectWithJSON:@{
		@"@type" : @"message",
		@"id" : flat[@"id"] ?: @0,
		@"is_outgoing" : flat[@"outgoing"] ?: @NO,
		@"is_channel_post" : flat[@"channelPost"] ?: @NO,
		@"via_bot_user_id" : flat[@"viaBotId"] ?: @0,
		@"date" : flat[@"date"] ?: @0,
		@"content" : TGFlattenMessageFixtureContent(flat),
	}];
	return withTyped;
}

TGMessagePresentation *TGFlattenMessageFixturePresentation(NSDictionary *flat) {
	return flat ? [TGMessagePresentation presentationOfFlat:TGFlattenMessageFixtureWithTypedMessage(flat) context:TGFlattenMessageFixtureContext()] : nil;
}

@implementation TGMessageItemBuilder (TGFlatFixture)

+ (TGMessageItem *)itemFromFlatMessage:(NSDictionary *)flat
								chatId:(int64_t)chatId
					   reuseIdentifier:(NSString *)reuseIdentifier
						  albumMembers:(NSArray *)albumMembers
							  resolved:(TGMessageItemResolvedInputs *)resolved {
	return [self itemFromPresentation:[TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageFixtureContext()] chatId:chatId
					  reuseIdentifier:reuseIdentifier
						 albumMembers:albumMembers
							 resolved:resolved];
}

@end

TGFlattenContext *TGFlattenMessageFixtureContext(void) {
	TGFlattenContext *context = [TGFlattenContext new];
	context.myUserId = 1001;
	context.ignoresSensitiveContentRestrictions = NO;
	context.chatsById = @{
		@2001 : [TDChat objectWithJSON:@{@"@type" : @"chat",
			@"id" : @2001,
			@"title" : @"Test Group",
			@"type" : @{@"@type" : @"chatTypeBasicGroup", @"basic_group_id" : @1}}],
		@3001 : [TDChat objectWithJSON:@{@"@type" : @"chat",
			@"id" : @3001,
			@"title" : @"News Channel",
			@"type" : @{@"@type" : @"chatTypeSupergroup", @"supergroup_id" : @3, @"is_channel" : @YES}}],
		@4001 : [TDChat objectWithJSON:@{@"@type" : @"chat",
			@"id" : @4001,
			@"title" : @"Secret Peer",
			@"type" : @{@"@type" : @"chatTypeSecret", @"secret_chat_id" : @4, @"user_id" : @5}}],
	};
	context.userName = ^NSString *(int64_t userId) {
		if (userId == 1001)
			return @"Alice";
		if (userId == 1002)
			return @"Bob";
		return nil;
	};
	context.botServiceText = ^NSString *(NSDictionary *message) {
		return nil;
	};
	context.secretServiceText = ^NSString *(NSDictionary *message) {
		NSString *kind = TGFlattenDictOf(TGFlattenDictOf(message)[@"content"])[@"@type"];
		if ([kind isEqualToString:@"messageScreenshotTaken"])
			return @"Secret wording: screenshot taken";
		if ([kind isEqualToString:@"messageChatSetMessageAutoDeleteTime"])
			return @"Secret wording: self-destruct timer changed";
		return nil;
	};
	context.rememberFileState = ^(NSDictionary *file) {
	};
	context.reactionChips = ^NSArray *(NSDictionary *interactionInfo, int64_t __unused chatId) {
		NSArray *reactions = TGFlattenDictOf(TGFlattenDictOf(interactionInfo)[@"reactions"])[@"reactions"];
		if (![reactions isKindOfClass:NSArray.class])
			return @[];
		NSMutableArray *chips = [NSMutableArray array];
		for (NSDictionary *r in reactions) {
			[chips addObject:@{
				@"emoji" : TGFlattenDictOf(TGFlattenDictOf(r)[@"type"])[@"emoji"] ?: @"",
				@"count" : TGFlattenDictOf(r)[@"total_count"] ?: @0,
				@"chosen" : @([TGFlattenDictOf(r)[@"is_chosen"] respondsToSelector:@selector(boolValue)] && [TGFlattenDictOf(r)[@"is_chosen"] boolValue]),
			}];
		}
		return chips;
	};
	context.reactionSummary = ^NSString *(NSArray *chips) {
		NSMutableArray *parts = [NSMutableArray array];
		for (NSDictionary *chip in chips)
			[parts addObject:[NSString stringWithFormat:@"%@ %ld",
								 TGFlattenDictOf(chip)[@"emoji"], (long)[TGFlattenDictOf(chip)[@"count"] integerValue]]];
		return [parts componentsJoinedByString:@"  "];
	};
	return context;
}
