#import "TGServiceSharedLine.h"
#import "TDMessageContent.h"
#import "TGLocalization.h"
#import "TGFlattenValues.h"
#import "TDBotWriteAccessAllowReason.h"

static NSString *TGSharedLineString(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : nil;
}

static NSString *TGSharedUserName(NSDictionary *user) {
	if (![user isKindOfClass:[NSDictionary class]])
		return nil;
	NSString *first = TGSharedLineString(TGFlattenDictOf(user)[@"first_name"]);
	NSString *last = TGSharedLineString(TGFlattenDictOf(user)[@"last_name"]);
	if (first && last)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first)
		return first;
	if (last)
		return last;
	NSString *username = TGSharedLineString(TGFlattenDictOf(user)[@"username"]);
	return username ? [@"@" stringByAppendingString:username] : nil;
}

static NSString *TGSharedUsersName(NSArray *users) {
	if (![users isKindOfClass:[NSArray class]] || ![TGFlattenCollectionOf(users) count])
		return nil;
	NSMutableArray *names = [NSMutableArray array];
	for (NSDictionary *user in TGFlattenCollectionOf(users)) {
		NSString *name = TGSharedUserName(user);
		if (name)
			[names addObject:name];
	}
	if (![TGFlattenCollectionOf(names) count])
		return nil;
	return [names componentsJoinedByString:@", "];
}

static NSString *TGBotWriteAccessLine(NSDictionary *content) {
	NSString *reason = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"@type"]);
	if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonLaunchedWebApp ||
		TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonAcceptedRequest)
		return TGL(@"Notification.BotWriteAllowedRequest",
			@"You allowed this bot to message you in the app.");
	if (TDBotWriteAccessAllowReasonKindForTypeName(reason) == TDBotWriteAccessAllowReasonKindBotWriteAccessAllowReasonConnectedWebsite) {
		NSString *domain = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"reason"])[@"domain_name"]);
		if (domain)
			return [NSString stringWithFormat:TGL(@"Notification.BotWriteAllowedWebsite",
									  @"You allowed this bot to message you when you logged in on %@."),
				domain];
	}
	return TGL(@"Notification.BotWriteAllowedMenu",
		@"You allowed this bot to message you when you added it to your attachment menu.");
}

NSString *TGServiceSharedLine(NSDictionary *content, NSString *ctype, NSString *botName) {
	if (![content isKindOfClass:[NSDictionary class]] || !TGFlattenLength(ctype))
		return nil;
	NSString *bot = TGSharedLineString(botName) ?: TGL(@"Chat.ServiceBot", @"the bot");

	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(ctype);
	switch (contentKind) {
		case TDMessageContentKindMessageUsersShared: {
			NSString *shared = TGSharedUsersName(TGFlattenDictOf(content)[@"users"]);
			if (!shared)
				return nil;
			return [NSString stringWithFormat:TGL(@"Notification.RequestedPeer",
									  @"You shared %1$@ with %2$@."), shared, bot];
		}
		case TDMessageContentKindMessageChatShared: {
			NSString *title = TGSharedLineString(TGFlattenDictOf(TGFlattenDictOf(content)[@"chat"])[@"title"]);
			if (!title)
				return nil;
			return [NSString stringWithFormat:TGL(@"Notification.RequestedPeer",
									  @"You shared %1$@ with %2$@."), title, bot];
		}
		case TDMessageContentKindMessageBotWriteAccessAllowed:
			return TGBotWriteAccessLine(content);
		default:
			break;
	}
	return nil;
}
