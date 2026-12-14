#import "TDChat.h"
#import "TGReactionService.h"
#import "TDFixtures.h"
#import "tg_flatten_message_fixture.h"
#import "TGFlattenValues.h"
#import "TDLib.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "../../src/TDLibClient/TGClient+Reactions.h"

static NSDictionary *TGFlattenMessageFixtureContent(NSDictionary *flat) {
	NSMutableDictionary *content = [@{@"@type" : flat[@"kind"] ?: @"messageText"} mutableCopy];
	if ([flat[@"kind"] isEqualToString:@"messagePhoto"])
		content[@"photo"] = TDFixtureJSON(@"photo", @{ @"sizes" : @[TDFixtureJSON(@"photoSize", @{ @"type" : @"m",
			@"photo" : TDFixtureJSON(@"file", @{ @"id" : flat[@"photoId"] ?: @0}),
			@"width" : flat[@"photoWidth"] ?: @0, @"height" : flat[@"photoHeight"] ?: @0})]});
	if ([flat[@"kind"] isEqualToString:@"messageLiveLocation"]) {
		content[@"location"] = TDFixtureJSON(@"liveLocation", @{ @"live_period" : flat[@"livePeriod"] ?: @0});
		content[@"expires_in"] = flat[@"expiresIn"] ?: @0;
	}
	if ([flat[@"text"] isKindOfClass:NSString.class])
		content[@"text"] = TDFixtureJSON(@"formattedText", @{ @"text" : flat[@"text"], @"entities" : @[]});
	NSString *caption = flat[@"captionText"] ?: flat[@"caption"];
	if (caption)
		content[@"caption"] = TDFixtureJSON(@"formattedText", @{ @"text" : caption, @"entities" : @[]});
	content[@"show_caption_above_media"] = flat[@"captionAboveMedia"] ?: @NO;
	return content;
}

TDMessage *TGFlattenMessageFixtureMessage(NSDictionary *json) {
	NSMutableDictionary *message = [json mutableCopy];
	message[@"@type"] = @"message";
	return [TDMessage objectWithJSON:message];
}

NSDictionary *TGFlattenMessageFixtureWithTypedMessage(NSDictionary *flat) {
	if (flat[TGMessageModelKey])
		return flat;
	NSMutableDictionary *withTyped = [flat mutableCopy];
	withTyped[TGMessageModelKey] = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : flat[@"id"] ?: @0,
		@"is_outgoing" : flat[@"outgoing"] ?: @NO,
		@"is_channel_post" : flat[@"channelPost"] ?: @NO,
		@"via_bot_user_id" : flat[@"viaBotId"] ?: @0,
		@"date" : flat[@"date"] ?: @0,
		@"content" : TGFlattenMessageFixtureContent(flat),
	})];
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
		@2001 : [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @2001,
			@"title" : @"Test Group",
			@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @1})})],
		@3001 : [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @3001,
			@"title" : @"News Channel",
			@"type" : TDFixtureJSON(@"chatTypeSupergroup", @{ @"supergroup_id" : @3, @"is_channel" : @YES})})],
		@4001 : [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
			@"id" : @4001,
			@"title" : @"Secret Peer",
			@"type" : TDFixtureJSON(@"chatTypeSecret", @{ @"secret_chat_id" : @4, @"user_id" : @5})})],
	};
	context.userName = ^NSString *(int64_t userId) {
		if (userId == 1001)
			return @"Alice";
		if (userId == 1002)
			return @"Bob";
		return nil;
	};
	context.botServiceText = ^NSString *(TDMessage *message) {
		return nil;
	};
	context.secretServiceText = ^NSString *(TDMessage *message) {
		TDMessageContentKind kind = message.content.kind;
		if (kind == TDMessageContentKindMessageScreenshotTaken)
			return @"Secret wording: screenshot taken";
		if (kind == TDMessageContentKindMessageChatSetMessageAutoDeleteTime)
			return @"Secret wording: self-destruct timer changed";
		return nil;
	};
	context.rememberFileState = ^(TDFile *file) {
	};
	context.reactionChips = ^NSArray *(TDMessageInteractionInfo *interactionInfo, int64_t chatId) {
		return [TGReactionService reactionChipsFromTypedInfo:interactionInfo chatId:chatId];
	};
	context.reactionSummary = ^NSString *(NSArray *chips) {
		return [TGReactionService reactionSummaryFromChips:chips];
	};
	return context;
}
